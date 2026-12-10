-- Modo Jefe de Personal en móvil (v2): base del trabajador, saldo y aviso de cobertura en
-- solicitudes, corrección de fichajes con auditoría, asignación de huecos, vista semanal y
-- contador de pendientes. Plan: docs/plans/perfiles_jefaturas_y_multirol.md

-- ---------------------------------------------------------------------------
-- Utilidades
-- ---------------------------------------------------------------------------

-- Rango real de un turno a partir de su día y sus horas (fin <= inicio = termina al día siguiente)
create or replace function public.fn_jp_turno_rango(p_fecha timestamptz, p_hora_inicio text, p_hora_fin text)
returns tstzrange
language sql stable
set search_path to 'public'
as $$
  select tstzrange(
    ((p_fecha at time zone 'Europe/Madrid')::date + coalesce(nullif(p_hora_inicio, ''), '00:00')::time)
      at time zone 'Europe/Madrid',
    ((p_fecha at time zone 'Europe/Madrid')::date + coalesce(nullif(p_hora_fin, ''), '23:59')::time
      + case when coalesce(nullif(p_hora_fin, ''), '23:59')::time <= coalesce(nullif(p_hora_inicio, ''), '00:00')::time
             then interval '1 day' else interval '0' end)
      at time zone 'Europe/Madrid',
    '[)')
$$;

-- true si el trabajador tiene vacaciones o ausencia aprobada ese día
create or replace function public.fn_jp_ausente_en(p_personal_id uuid, p_fecha date)
returns boolean
language sql stable security definer
set search_path to 'public'
as $$
  select exists (
    select 1 from public.vacaciones x
     where x.id_personal = p_personal_id and lower(x.estado) = 'aprobada' and coalesce(x.activo, true)
       and p_fecha between x.fecha_inicio::date and x.fecha_fin::date
    union all
    select 1 from public.ausencias x
     where x.id_personal = p_personal_id and lower(x.estado) = 'aprobada' and coalesce(x.activo, true)
       and p_fecha between x.fecha_inicio::date and x.fecha_fin::date)
$$;

-- Horario de un hueco: el de la plantilla de la dotación o, si no hay, el estándar de la franja
create or replace function public.fn_jp_horario_hueco(p_fecha date, p_franja text, p_dotacion_id uuid)
returns table (hora_inicio text, hora_fin text, rango tstzrange, base_id uuid, contrato_id uuid, dotacion text)
language plpgsql stable security definer
set search_path to 'public'
as $$
#variable_conflict use_column
declare
  v_empresa uuid := public.fn_jp_exigir_rol();
  v_hi text;
  v_hf text;
  v_base uuid;
  v_contrato uuid;
  v_nombre text;
begin
  if p_dotacion_id is not null then
    select to_char(pt.hora_inicio, 'HH24:MI'), to_char(pt.hora_fin, 'HH24:MI'), d.base_id, d.contrato_id, d.nombre
      into v_hi, v_hf, v_base, v_contrato, v_nombre
      from public.dotaciones d
      left join public.plantillas_turnos pt on pt.id = d.plantilla_turno_id
     where d.id = p_dotacion_id and d.empresa_id = v_empresa;
    if not found then
      raise exception 'La dotación no existe' using errcode = 'P0002';
    end if;
  end if;
  v_hi := coalesce(v_hi, case p_franja when 'manana' then '07:00' when 'tarde' then '15:00' else '23:00' end);
  v_hf := coalesce(v_hf, case p_franja when 'manana' then '15:00' when 'tarde' then '23:00' else '07:00' end);
  return query select v_hi, v_hf,
    public.fn_jp_turno_rango((p_fecha::timestamp at time zone 'Europe/Madrid'), v_hi, v_hf),
    v_base, v_contrato, v_nombre;
end;
$$;

-- ---------------------------------------------------------------------------
-- Plantilla: añade la base del trabajador
-- ---------------------------------------------------------------------------
drop function if exists public.fn_jp_estado_personal();
create function public.fn_jp_estado_personal()
returns table (
  personal_id uuid, nombre text, apellidos text, categoria text, telefono text, email text,
  estado text, detalle text, es_propio boolean, base text
)
language plpgsql stable security definer
set search_path to 'public'
as $$
#variable_conflict use_column
declare
  v_empresa uuid := public.fn_jp_exigir_rol();
  v_hoy date := (now() at time zone 'Europe/Madrid')::date;
begin
  return query
  with ultimo as (
    select distinct on (r.personal_id) r.personal_id, r.tipo, r.vehiculo_matricula
      from public.registros_horarios r
     where r.empresa_id = v_empresa and coalesce(r.activo, true)
       and r.fecha_hora > now() - interval '36 hours'
     order by r.personal_id, r.fecha_hora desc
  ),
  ausencia as (
    select v.id_personal as pid, 'Vacaciones'::text as motivo
      from public.vacaciones v
     where v.empresa_id = v_empresa and coalesce(v.activo, true) and lower(v.estado) = 'aprobada'
       and v_hoy between v.fecha_inicio::date and v.fecha_fin::date
    union all
    select a.id_personal, coalesce(t.nombre::text, 'Ausencia')
      from public.ausencias a
      left join public.tipos_ausencia t on t.id = a.id_tipo_ausencia
     where a.empresa_id = v_empresa and coalesce(a.activo, true) and lower(a.estado) = 'aprobada'
       and v_hoy between a.fecha_inicio::date and a.fecha_fin::date
  )
  select p.id, p.nombre, p.apellidos, coalesce(p.categoria, p.categoria_servicio),
         coalesce(nullif(p.movil, ''), p.telefono), p.email,
         case when u.tipo = 'entrada' then 'en_turno'
              when exists (select 1 from ausencia x where x.pid = p.id) then 'ausente'
              else 'libre' end,
         case when u.tipo = 'entrada' then u.vehiculo_matricula
              else (select x.motivo from ausencia x where x.pid = p.id limit 1) end,
         p.usuario_id = auth.uid(),
         b.nombre::text
    from public.tpersonal p
    left join ultimo u on u.personal_id = p.id
    left join public.bases b on b.id = p.base_id
   where p.empresa_id = v_empresa and coalesce(p.activo, true)
   order by p.apellidos, p.nombre;
end;
$$;

-- ---------------------------------------------------------------------------
-- Cuadrante: horario de la franja, base de cada turno y detalle de huecos por dotación
-- ---------------------------------------------------------------------------
create or replace function public.fn_jp_cuadrante(p_fecha date)
returns jsonb
language plpgsql stable security definer
set search_path to 'public'
as $$
#variable_conflict use_column
declare
  v_empresa uuid := public.fn_jp_exigir_rol();
  v_dow int := extract(isodow from p_fecha)::int;
begin
  return (
    with turnos_dia as (
      select public.fn_jp_franja(t."tipoTurno", t."horaInicio") as franja,
             t.id as turno_id, t."idPersonal" as personal_id,
             t."nombrePersonal" as nombre, t."categoriaPersonal" as categoria,
             t."horaInicio" as hora_inicio, t."horaFin" as hora_fin, v.matricula,
             b.nombre::text as base, t."idDotacion" as dotacion_id,
             case when t."idPersonal" ~* '^[0-9a-f-]{36}$'
                  then public.fn_jp_ausente_en(t."idPersonal"::uuid, p_fecha) else false end as ausente
        from public.turnos t
        left join public.tvehiculos v on v.id::text = t."idVehiculo"
        left join public.bases b on b.id::text = t."idBase"
       where t.empresa_id = v_empresa and coalesce(t.activo, true)
         and (t."fechaInicio" at time zone 'Europe/Madrid')::date = p_fecha
    ),
    dot as (
      select d.id, d.nombre::text as nombre, b.nombre::text as base,
             public.fn_jp_franja(pt.tipo_turno, pt.hora_inicio::text) as franja,
             to_char(pt.hora_inicio, 'HH24:MI') as hi, to_char(pt.hora_fin, 'HH24:MI') as hf,
             coalesce(d.cantidad_unidades, 0) as cantidad
        from public.dotaciones d
        left join public.plantillas_turnos pt on pt.id = d.plantilla_turno_id
        left join public.bases b on b.id = d.base_id
       where d.empresa_id = v_empresa and coalesce(d.activo, true)
         and d.fecha_inicio <= p_fecha and (d.fecha_fin is null or d.fecha_fin >= p_fecha)
         and case v_dow when 1 then d.aplica_lunes when 2 then d.aplica_martes when 3 then d.aplica_miercoles
                        when 4 then d.aplica_jueves when 5 then d.aplica_viernes when 6 then d.aplica_sabado
                        else d.aplica_domingo end
    ),
    dot_faltan as (
      select d.*, d.cantidad - (select count(*) from turnos_dia td
                                 where td.dotacion_id = d.id and not td.ausente)::int as faltan
        from dot d
    ),
    requerido as (
      select franja, sum(cantidad)::int as total, min(hi) as hi, max(hf) as hf from dot group by 1
    ),
    franjas as (select unnest(array['manana', 'tarde', 'noche']) as franja)
    select coalesce(jsonb_agg(jsonb_build_object(
             'franja', f.franja,
             'requerido', coalesce(r.total, 0),
             'cubierto', (select count(*) from turnos_dia td where td.franja = f.franja and not td.ausente),
             'hora_inicio', r.hi,
             'hora_fin', r.hf,
             'turnos', coalesce((select jsonb_agg(to_jsonb(td) - 'franja' order by td.hora_inicio, td.nombre)
                                   from turnos_dia td where td.franja = f.franja), '[]'::jsonb),
             'huecos_detalle', coalesce((select jsonb_agg(jsonb_build_object(
                                   'dotacion_id', df.id, 'dotacion', df.nombre, 'base', df.base,
                                   'faltan', df.faltan) order by df.nombre)
                                   from dot_faltan df where df.franja = f.franja and df.faltan > 0), '[]'::jsonb)
           ) order by array_position(array['manana', 'tarde', 'noche'], f.franja)), '[]'::jsonb)
      from franjas f
      left join requerido r on r.franja = f.franja
  );
end;
$$;

-- Semana: cobertura por franja de 7 días desde p_desde
create or replace function public.fn_jp_cuadrante_semana(p_desde date)
returns jsonb
language plpgsql stable security definer
set search_path to 'public'
as $$
begin
  perform public.fn_jp_exigir_rol();
  return (
    select coalesce(jsonb_agg(jsonb_build_object(
             'fecha', d::date,
             'franjas', (select coalesce(jsonb_agg(jsonb_build_object(
                            'franja', c ->> 'franja',
                            'requerido', (c ->> 'requerido')::int,
                            'cubierto', (c ->> 'cubierto')::int)), '[]'::jsonb)
                           from jsonb_array_elements(public.fn_jp_cuadrante(d::date)) c)
           ) order by d), '[]'::jsonb)
      from generate_series(p_desde::timestamp, (p_desde + 6)::timestamp, interval '1 day') d
  );
end;
$$;

-- ---------------------------------------------------------------------------
-- Asignar huecos
-- ---------------------------------------------------------------------------

-- Personal que puede cubrir un hueco, ordenado por idoneidad (0-100):
-- 30 base + 40 si respeta 12 h de descanso + 20 si es de la misma base + hasta 10 por poca carga semanal
create or replace function public.fn_jp_candidatos_hueco(p_fecha date, p_franja text, p_dotacion_id uuid default null)
returns table (
  personal_id uuid, nombre text, categoria text, base text, idoneidad integer,
  descanso_ok boolean, misma_base boolean, turnos_semana integer
)
language plpgsql stable security definer
set search_path to 'public'
as $$
#variable_conflict use_column
declare
  v_empresa uuid := public.fn_jp_exigir_rol();
  v_h record;
  v_semana date := date_trunc('week', p_fecha::timestamp)::date;
begin
  select * into v_h from public.fn_jp_horario_hueco(p_fecha, p_franja, p_dotacion_id);
  return query
  with cand as (
    select p.id, trim(p.nombre || ' ' || coalesce(p.apellidos, '')) as nom,
           coalesce(p.categoria, p.categoria_servicio) as cat, b.nombre::text as base_nombre,
           coalesce(v_h.base_id is not null and p.base_id = v_h.base_id, false) as misma,
           not exists (
             select 1 from public.turnos t
              where t."idPersonal" = p.id::text and coalesce(t.activo, true)
                and public.fn_jp_turno_rango(t."fechaInicio", t."horaInicio", t."horaFin")
                    && tstzrange(lower(v_h.rango) - interval '12 hours', upper(v_h.rango) + interval '12 hours')
           ) as descanso,
           (select count(*) from public.turnos t
             where t."idPersonal" = p.id::text and coalesce(t.activo, true)
               and (t."fechaInicio" at time zone 'Europe/Madrid')::date between v_semana and v_semana + 6)::int as sem
      from public.tpersonal p
      left join public.bases b on b.id = p.base_id
     where p.empresa_id = v_empresa and coalesce(p.activo, true)
       and not public.fn_jp_ausente_en(p.id, p_fecha)
       and not exists (
         select 1 from public.turnos t
          where t."idPersonal" = p.id::text and coalesce(t.activo, true)
            and public.fn_jp_turno_rango(t."fechaInicio", t."horaInicio", t."horaFin") && v_h.rango)
  )
  select c.id, c.nom, c.cat, c.base_nombre,
         least(100, 30 + case when c.descanso then 40 else 0 end + case when c.misma then 20 else 0 end
                    + greatest(0, 10 - 2 * c.sem))::int as idoneidad,
         c.descanso, c.misma, c.sem
    from cand c
   order by 5 desc, c.sem, c.nom
   limit 20;
end;
$$;

-- Crea el turno del trabajador para cubrir el hueco y le avisa. Devuelve el id del turno.
create or replace function public.fn_jp_asignar_hueco(
  p_fecha date, p_franja text, p_personal_id uuid, p_dotacion_id uuid default null)
returns uuid
language plpgsql security definer
set search_path to 'public'
as $$
declare
  v_empresa uuid := public.fn_jp_exigir_rol();
  v_h record;
  v_p public.tpersonal%rowtype;
  v_id uuid;
  v_franja_txt text := case p_franja when 'manana' then 'mañana' else p_franja end;
begin
  if p_franja not in ('manana', 'tarde', 'noche') then
    raise exception 'Franja no válida' using errcode = '22023';
  end if;
  if p_fecha < (now() at time zone 'Europe/Madrid')::date then
    raise exception 'No se pueden asignar turnos en días pasados' using errcode = '22023';
  end if;
  select * into v_h from public.fn_jp_horario_hueco(p_fecha, p_franja, p_dotacion_id);
  select * into v_p from public.tpersonal
   where id = p_personal_id and empresa_id = v_empresa and coalesce(activo, true);
  if not found then
    raise exception 'Trabajador no encontrado' using errcode = 'P0002';
  end if;
  if public.fn_jp_ausente_en(v_p.id, p_fecha) then
    raise exception 'El trabajador tiene vacaciones o una ausencia aprobada ese día' using errcode = '22023';
  end if;
  if exists (select 1 from public.turnos t
              where t."idPersonal" = v_p.id::text and coalesce(t.activo, true)
                and public.fn_jp_turno_rango(t."fechaInicio", t."horaInicio", t."horaFin") && v_h.rango) then
    raise exception 'El trabajador ya tiene un turno que se solapa con este' using errcode = '22023';
  end if;

  insert into public.turnos (
    "idPersonal", "nombrePersonal", "tipoTurno", "fechaInicio", "fechaFin", "horaInicio", "horaFin",
    "idBase", "categoriaPersonal", "idDotacion", "idContrato", observaciones, activo, origen, validado, empresa_id
  ) values (
    v_p.id::text, trim(v_p.nombre || ' ' || coalesce(v_p.apellidos, '')), p_franja,
    lower(v_h.rango), upper(v_h.rango), v_h.hora_inicio, v_h.hora_fin,
    coalesce(v_h.base_id, v_p.base_id)::text, coalesce(v_p.categoria, v_p.categoria_servicio),
    p_dotacion_id, v_h.contrato_id::text, 'Asignado por jefatura de personal desde la app',
    true, 'cuadrante', true, v_empresa
  ) returning id into v_id;

  if v_p.usuario_id is not null and v_p.usuario_id <> auth.uid() then
    insert into public.tnotificaciones (
      empresa_id, usuario_destino_id, tipo, titulo, mensaje, entidad_tipo, entidad_id, leida, metadata
    ) values (
      v_empresa, v_p.usuario_id, 'cambio_turno', 'Nuevo turno asignado',
      'Se te ha asignado el turno de ' || v_franja_txt || ' del ' || to_char(p_fecha, 'DD/MM')
        || ' (' || v_h.hora_inicio || '–' || v_h.hora_fin || ').',
      'turno', v_id::text, false, jsonb_build_object('origen', 'asignacion_jefatura', 'turno_id', v_id)
    );
  end if;
  return v_id;
end;
$$;

-- ---------------------------------------------------------------------------
-- Solicitudes: saldo del año, aviso de cobertura y referencia del justificante
-- ---------------------------------------------------------------------------

-- "Deja 1 hueco el 23/12 turno noche" si aprobar la solicitud descubre algún turno
create or replace function public.fn_jp_aviso_cobertura(p_personal_id uuid, p_desde date, p_hasta date)
returns text
language plpgsql stable security definer
set search_path to 'public'
as $$
declare
  v_dia date;
  v_franja text;
  v_c jsonb;
  v_n int := 0;
  v_primero text;
begin
  for v_dia, v_franja in
    select (t."fechaInicio" at time zone 'Europe/Madrid')::date, public.fn_jp_franja(t."tipoTurno", t."horaInicio")
      from public.turnos t
     where t."idPersonal" = p_personal_id::text and coalesce(t.activo, true)
       and (t."fechaInicio" at time zone 'Europe/Madrid')::date between p_desde and p_hasta
     order by 1
     limit 31
  loop
    select c into v_c from jsonb_array_elements(public.fn_jp_cuadrante(v_dia)) c where c ->> 'franja' = v_franja;
    if coalesce((v_c ->> 'requerido')::int, 0) > 0
       and coalesce((v_c ->> 'cubierto')::int, 0) - 1 < (v_c ->> 'requerido')::int then
      v_n := v_n + 1;
      if v_primero is null then
        v_primero := to_char(v_dia, 'DD/MM') || ' turno ' || case v_franja when 'manana' then 'mañana' else v_franja end;
      end if;
    end if;
  end loop;
  if v_n = 0 then
    return null;
  end if;
  return case when v_n = 1 then 'Deja 1 hueco el ' || v_primero
              else 'Deja ' || v_n || ' huecos (el primero, ' || v_primero || ')' end;
end;
$$;

drop function if exists public.fn_jp_solicitudes(text);
create function public.fn_jp_solicitudes(p_estado text)
returns table (
  tipo text, id uuid, personal_id uuid, personal_nombre text, categoria text, motivo_nombre text,
  fecha_inicio date, fecha_fin date, dias integer, estado text, motivo text, observaciones text,
  tiene_documento boolean, es_propia boolean, solicitada_at timestamptz, resuelta_at timestamptz,
  saldo_disponible integer, aviso_cobertura text, documento_ref text
)
language plpgsql stable security definer
set search_path to 'public'
as $$
#variable_conflict use_column
declare
  v_empresa uuid := public.fn_jp_exigir_rol();
  v_estado text := lower(coalesce(p_estado, 'pendiente'));
  v_pend boolean := lower(coalesce(p_estado, 'pendiente')) = 'pendiente';
begin
  return query
  select s.* from (
    select 'vacaciones'::text as s_tipo, v.id as s_id, p.id as s_pid,
           trim(p.nombre || ' ' || coalesce(p.apellidos, '')) as s_nombre,
           coalesce(p.categoria, p.categoria_servicio) as s_cat, 'Vacaciones'::text as s_motivo_nombre,
           v.fecha_inicio::date as s_fi, v.fecha_fin::date as s_ff, v.dias_solicitados as s_dias,
           lower(v.estado) as s_estado, null::text as s_motivo, v.observaciones as s_obs,
           v.documento_adjunto is not null as s_doc, p.usuario_id = auth.uid() as s_propia,
           coalesce(v.fecha_solicitud, v.created_at) as s_creada, v.fecha_aprobacion as s_resuelta,
           (select x.dias_disponibles from public.fn_saldos_ausencia(p.id, extract(year from v.fecha_inicio)::int) x
             where x.es_vacaciones and x.dias_totales is not null limit 1) as s_saldo,
           case when v_pend then public.fn_jp_aviso_cobertura(p.id, v.fecha_inicio::date, v.fecha_fin::date) end
             as s_aviso,
           v.documento_adjunto::text as s_doc_ref
      from public.vacaciones v
      join public.tpersonal p on p.id = v.id_personal
     where v.empresa_id = v_empresa and coalesce(v.activo, true) and lower(v.estado) = v_estado
    union all
    select 'ausencia'::text, a.id, p.id, trim(p.nombre || ' ' || coalesce(p.apellidos, '')),
           coalesce(p.categoria, p.categoria_servicio), coalesce(t.nombre::text, 'Ausencia'),
           a.fecha_inicio::date, a.fecha_fin::date,
           public.fn_dias_computables(a.fecha_inicio::date, a.fecha_fin::date, t.computo_dias, v_empresa),
           lower(a.estado), a.motivo, a.observaciones,
           a.documento_adjunto is not null or a.documento_storage_path is not null,
           p.usuario_id = auth.uid(), a.created_at, a.fecha_aprobacion,
           (select x.dias_disponibles from public.fn_saldos_ausencia(p.id, extract(year from a.fecha_inicio)::int) x
             where x.id_tipo_ausencia = a.id_tipo_ausencia and x.dias_totales is not null limit 1),
           case when v_pend then public.fn_jp_aviso_cobertura(p.id, a.fecha_inicio::date, a.fecha_fin::date) end,
           coalesce(a.documento_storage_path, a.documento_adjunto)::text
      from public.ausencias a
      join public.tpersonal p on p.id = a.id_personal
      left join public.tipos_ausencia t on t.id = a.id_tipo_ausencia
     where a.empresa_id = v_empresa and coalesce(a.activo, true) and lower(a.estado) = v_estado
  ) s
  order by case when v_estado = 'pendiente' then s.s_fi end asc,
           s.s_resuelta desc nulls last, s.s_fi desc
  limit 200;
end;
$$;

-- Contador ligero para el selector de modo
create or replace function public.fn_jp_pendientes()
returns integer
language plpgsql stable security definer
set search_path to 'public'
as $$
declare
  v_empresa uuid := public.fn_jp_exigir_rol();
begin
  return (select count(*) from public.vacaciones v where v.empresa_id = v_empresa
            and coalesce(v.activo, true) and lower(v.estado) = 'pendiente')
       + (select count(*) from public.ausencias a where a.empresa_id = v_empresa
            and coalesce(a.activo, true) and lower(a.estado) = 'pendiente');
end;
$$;

-- ---------------------------------------------------------------------------
-- Corrección de fichajes con auditoría
-- ---------------------------------------------------------------------------
create table if not exists public.jp_correcciones_fichaje (
  id uuid primary key default gen_random_uuid(),
  empresa_id uuid not null,
  inicio_turno_id uuid references public.inicios_turno(id) on delete set null,
  personal_id uuid not null,
  personal_nombre text,
  entrada_anterior timestamptz,
  salida_anterior timestamptz,
  entrada_nueva timestamptz not null,
  salida_nueva timestamptz not null,
  motivo text not null,
  corregido_por uuid not null,
  corregido_por_nombre text,
  created_at timestamptz not null default now()
);

create index if not exists jp_correcciones_fichaje_empresa_fecha_idx
  on public.jp_correcciones_fichaje (empresa_id, created_at desc);
create index if not exists jp_correcciones_fichaje_personal_idx
  on public.jp_correcciones_fichaje (personal_id);

alter table public.jp_correcciones_fichaje enable row level security;

-- Solo lectura: jefatura de la empresa o el propio trabajador. Se escribe vía fn_jp_corregir_fichaje.
drop policy if exists jp_correcciones_fichaje_select on public.jp_correcciones_fichaje;
create policy jp_correcciones_fichaje_select on public.jp_correcciones_fichaje
  for select to authenticated
  using (empresa_id = (select public.fn_mi_empresa_id())
         and (public.fn_rol_en(array['admin', 'jefe_personal'])
              or personal_id = (select public.fn_mi_personal_id())));

-- Corrige la entrada y la salida de una jornada (motivo obligatorio). Nunca los fichajes propios.
create or replace function public.fn_jp_corregir_fichaje(
  p_inicio_id uuid, p_entrada timestamptz, p_salida timestamptz, p_motivo text)
returns void
language plpgsql security definer
set search_path to 'public'
as $$
declare
  v_empresa uuid := public.fn_jp_exigir_rol();
  v_motivo text := nullif(btrim(coalesce(p_motivo, '')), '');
  v_it public.inicios_turno%rowtype;
  v_usuario uuid;
  v_ent_id uuid;
  v_ent_ant timestamptz;
  v_sal_id uuid;
  v_sal_ant timestamptz;
  v_corrector text;
begin
  select * into v_it from public.inicios_turno where id = p_inicio_id and empresa_id = v_empresa;
  if not found then
    raise exception 'El fichaje no existe' using errcode = 'P0002';
  end if;
  select p.usuario_id into v_usuario from public.tpersonal p where p.id = v_it.personal_id;
  if v_usuario = auth.uid() then
    raise exception 'No puedes corregir tus propios fichajes' using errcode = '42501';
  end if;
  if v_motivo is null then
    raise exception 'Indica el motivo de la corrección' using errcode = '22023';
  end if;
  if p_entrada is null or p_salida is null or p_salida <= p_entrada then
    raise exception 'La salida debe ser posterior a la entrada' using errcode = '22023';
  end if;
  if p_salida > now() then
    raise exception 'La salida no puede ser posterior a ahora' using errcode = '22023';
  end if;
  if p_salida - p_entrada > interval '24 hours' then
    raise exception 'Una jornada no puede durar más de 24 horas' using errcode = '22023';
  end if;

  -- Registro de entrada: el enlazado o el más cercano al inicio de turno
  v_ent_id := v_it.registro_entrada_id;
  if v_ent_id is null then
    select r.id into v_ent_id from public.registros_horarios r
     where r.personal_id = v_it.personal_id and r.tipo = 'entrada' and coalesce(r.activo, true)
       and r.fecha_hora between v_it.created_at - interval '3 hours' and v_it.created_at + interval '3 hours'
     order by abs(extract(epoch from (r.fecha_hora - v_it.created_at))) limit 1;
  end if;
  select r.fecha_hora into v_ent_ant from public.registros_horarios r where r.id = v_ent_id;
  v_ent_ant := coalesce(v_ent_ant, v_it.created_at);

  -- Salida: la primera tras la entrada anterior, sin otra entrada entre medias
  select r.id, r.fecha_hora into v_sal_id, v_sal_ant from public.registros_horarios r
   where r.personal_id = v_it.personal_id and r.tipo = 'salida' and coalesce(r.activo, true)
     and r.fecha_hora >= v_ent_ant
     and not exists (select 1 from public.registros_horarios e
                      where e.personal_id = r.personal_id and e.tipo = 'entrada' and coalesce(e.activo, true)
                        and e.fecha_hora > v_ent_ant and e.fecha_hora < r.fecha_hora)
   order by r.fecha_hora limit 1;

  if v_ent_id is not null then
    update public.registros_horarios
       set fecha_hora = p_entrada, es_manual = true, usuario_manual_id = auth.uid(),
           notas = concat_ws(' · ', nullif(notas, ''), 'Entrada corregida por jefatura: ' || v_motivo)
     where id = v_ent_id;
  else
    insert into public.registros_horarios (
      personal_id, tipo, fecha_hora, notas, nombre_personal, estado, es_manual, usuario_manual_id,
      vehiculo_id, vehiculo_matricula, activo, empresa_id
    ) values (
      v_it.personal_id, 'entrada', p_entrada, 'Entrada corregida por jefatura: ' || v_motivo, v_it.personal_nombre,
      'normal', true, auth.uid(), v_it.vehiculo_id, v_it.vehiculo_matricula, true, v_empresa
    );
  end if;

  if v_sal_id is not null then
    update public.registros_horarios
       set fecha_hora = p_salida, es_manual = true, usuario_manual_id = auth.uid(),
           notas = concat_ws(' · ', nullif(notas, ''), 'Salida corregida por jefatura: ' || v_motivo)
     where id = v_sal_id;
  else
    insert into public.registros_horarios (
      personal_id, tipo, fecha_hora, notas, nombre_personal, estado, es_manual, usuario_manual_id,
      vehiculo_id, vehiculo_matricula, activo, empresa_id
    ) values (
      v_it.personal_id, 'salida', p_salida, 'Salida corregida por jefatura: ' || v_motivo, v_it.personal_nombre,
      'normal', true, auth.uid(), v_it.vehiculo_id, v_it.vehiculo_matricula, true, v_empresa
    );
  end if;

  update public.inicios_turno
     set fin_turno_at = coalesce(fin_turno_at, now()),
         hora_salida_declarada = p_salida,
         minutos_exceso = case when fin_previsto is null then null
                               else greatest(0, floor(extract(epoch from (p_salida - fin_previsto)) / 60))::int end,
         motivo_exceso = coalesce(motivo_exceso, 'olvido_fichar'),
         motivo_exceso_detalle = 'Corregido por jefatura: ' || v_motivo
   where id = p_inicio_id;

  select trim(p.nombre || ' ' || coalesce(p.apellidos, '')) into v_corrector
    from public.tpersonal p where p.usuario_id = auth.uid() and p.empresa_id = v_empresa limit 1;

  insert into public.jp_correcciones_fichaje (
    empresa_id, inicio_turno_id, personal_id, personal_nombre, entrada_anterior, salida_anterior,
    entrada_nueva, salida_nueva, motivo, corregido_por, corregido_por_nombre
  ) values (
    v_empresa, p_inicio_id, v_it.personal_id, v_it.personal_nombre, v_ent_ant,
    coalesce(v_sal_ant, v_it.hora_salida_declarada), p_entrada, p_salida, v_motivo, auth.uid(),
    coalesce(upper(v_corrector), 'JEFATURA')
  );

  if v_usuario is not null then
    insert into public.tnotificaciones (
      empresa_id, usuario_destino_id, tipo, titulo, mensaje, entidad_tipo, entidad_id, leida, metadata
    ) values (
      v_empresa, v_usuario, 'alerta', 'Fichaje corregido por jefatura',
      'Tu jornada queda de ' || to_char(p_entrada at time zone 'Europe/Madrid', 'DD/MM HH24:MI') || ' a '
        || to_char(p_salida at time zone 'Europe/Madrid', 'DD/MM HH24:MI') || '. Motivo: ' || v_motivo,
      'inicio_turno', p_inicio_id::text, false,
      jsonb_build_object('origen', 'correccion_jefatura', 'inicio_turno_id', p_inicio_id)
    );
  end if;
end;
$$;

-- Correcciones de los últimos 7 días (constancia de auditoría en la lista de fichajes)
create or replace function public.fn_jp_fichajes_corregidos()
returns table (
  id uuid, personal_nombre text, entrada_anterior timestamptz, salida_anterior timestamptz,
  entrada_nueva timestamptz, salida_nueva timestamptz, motivo text, corregido_por_nombre text,
  created_at timestamptz
)
language plpgsql stable security definer
set search_path to 'public'
as $$
#variable_conflict use_column
declare
  v_empresa uuid := public.fn_jp_exigir_rol();
begin
  return query
  select c.id, c.personal_nombre, c.entrada_anterior, c.salida_anterior, c.entrada_nueva, c.salida_nueva,
         c.motivo, c.corregido_por_nombre, c.created_at
    from public.jp_correcciones_fichaje c
   where c.empresa_id = v_empresa and c.created_at > now() - interval '7 days'
   order by c.created_at desc
   limit 30;
end;
$$;

-- ---------------------------------------------------------------------------
-- Permisos
-- ---------------------------------------------------------------------------
do $$
declare f text;
begin
  foreach f in array array[
    'fn_jp_turno_rango(timestamptz, text, text)', 'fn_jp_ausente_en(uuid, date)',
    'fn_jp_horario_hueco(date, text, uuid)', 'fn_jp_estado_personal()', 'fn_jp_cuadrante(date)',
    'fn_jp_cuadrante_semana(date)', 'fn_jp_candidatos_hueco(date, text, uuid)',
    'fn_jp_asignar_hueco(date, text, uuid, uuid)', 'fn_jp_aviso_cobertura(uuid, date, date)',
    'fn_jp_solicitudes(text)', 'fn_jp_pendientes()',
    'fn_jp_corregir_fichaje(uuid, timestamptz, timestamptz, text)', 'fn_jp_fichajes_corregidos()']
  loop
    execute format('revoke all on function public.%s from public, anon', f);
    execute format('grant execute on function public.%s to authenticated', f);
  end loop;
end
$$;

-- Las auxiliares sin control de rol propio no se exponen
revoke execute on function public.fn_jp_ausente_en(uuid, date) from authenticated;
revoke execute on function public.fn_jp_aviso_cobertura(uuid, date, date) from authenticated;
