-- Modo Jefe de Personal en la app móvil (multirol).
-- Lecturas agregadas y acciones (aprobar/rechazar solicitudes, validar/cerrar fichajes)
-- para admin y jefe_personal de la empresa del usuario.
-- Plan: docs/plans/perfiles_jefaturas_y_multirol.md

-- ---------------------------------------------------------------------------
-- Utilidades
-- ---------------------------------------------------------------------------
create or replace function public.fn_jp_exigir_rol()
returns uuid
language plpgsql stable security definer
set search_path to 'public'
as $$
declare
  v_empresa uuid := public.fn_mi_empresa_id();
begin
  if v_empresa is null or not public.fn_rol_en(array['admin', 'jefe_personal']) then
    raise exception 'Solo el jefe de personal o un administrador puede hacer esto' using errcode = '42501';
  end if;
  return v_empresa;
end;
$$;

-- Franja de un turno: tipo conocido o, si no, por hora de inicio (05-13 mañana, 13-21 tarde, resto noche)
create or replace function public.fn_jp_franja(p_tipo text, p_hora text)
returns text
language sql immutable
set search_path to 'public'
as $$
  select case
    when lower(coalesce(p_tipo, '')) in ('manana', 'mañana') then 'manana'
    when lower(coalesce(p_tipo, '')) = 'tarde' then 'tarde'
    when lower(coalesce(p_tipo, '')) = 'noche' then 'noche'
    when coalesce(nullif(split_part(p_hora, ':', 1), ''), '0')::int between 5 and 12 then 'manana'
    when coalesce(nullif(split_part(p_hora, ':', 1), ''), '0')::int between 13 and 20 then 'tarde'
    else 'noche'
  end
$$;

-- Estado de cada trabajador ahora: en_turno (último fichaje = entrada, <36 h), ausente (vacaciones o
-- ausencia aprobada hoy) o libre
create or replace function public.fn_jp_estado_personal()
returns table (
  personal_id uuid, nombre text, apellidos text, categoria text, telefono text, email text,
  estado text, detalle text, es_propio boolean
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
         p.usuario_id = auth.uid()
    from public.tpersonal p
    left join ultimo u on u.personal_id = p.id
   where p.empresa_id = v_empresa and coalesce(p.activo, true)
   order by p.apellidos, p.nombre;
end;
$$;

-- ---------------------------------------------------------------------------
-- Solicitudes (vacaciones + ausencias)
-- ---------------------------------------------------------------------------
create or replace function public.fn_jp_solicitudes(p_estado text)
returns table (
  tipo text, id uuid, personal_id uuid, personal_nombre text, categoria text, motivo_nombre text,
  fecha_inicio date, fecha_fin date, dias integer, estado text, motivo text, observaciones text,
  tiene_documento boolean, es_propia boolean, solicitada_at timestamptz, resuelta_at timestamptz
)
language plpgsql stable security definer
set search_path to 'public'
as $$
#variable_conflict use_column
declare
  v_empresa uuid := public.fn_jp_exigir_rol();
  v_estado text := lower(coalesce(p_estado, 'pendiente'));
begin
  return query
  select s.* from (
    select 'vacaciones'::text as s_tipo, v.id as s_id, p.id as s_pid,
           trim(p.nombre || ' ' || coalesce(p.apellidos, '')) as s_nombre,
           coalesce(p.categoria, p.categoria_servicio) as s_cat, 'Vacaciones'::text as s_motivo_nombre,
           v.fecha_inicio::date as s_fi, v.fecha_fin::date as s_ff, v.dias_solicitados as s_dias,
           lower(v.estado) as s_estado, null::text as s_motivo, v.observaciones as s_obs,
           v.documento_adjunto is not null as s_doc, p.usuario_id = auth.uid() as s_propia,
           coalesce(v.fecha_solicitud, v.created_at) as s_creada, v.fecha_aprobacion as s_resuelta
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
           p.usuario_id = auth.uid(), a.created_at, a.fecha_aprobacion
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

-- Aprueba o rechaza una solicitud pendiente. El jefe de personal SÍ puede aprobar las suyas.
-- Avisa al trabajador (salvo que sea quien la resuelve).
create or replace function public.fn_jp_resolver_solicitud(
  p_tipo text, p_id uuid, p_aprobar boolean, p_motivo text default null)
returns void
language plpgsql security definer
set search_path to 'public'
as $$
declare
  v_empresa uuid := public.fn_jp_exigir_rol();
  v_motivo text := nullif(btrim(coalesce(p_motivo, '')), '');
  v_personal uuid;
  v_usuario uuid;
  v_fi date;
  v_ff date;
  v_que text;
  v_tipo_notif text;
begin
  if not p_aprobar and v_motivo is null then
    raise exception 'Indica el motivo del rechazo' using errcode = '22023';
  end if;

  if p_tipo = 'vacaciones' then
    update public.vacaciones v
       set estado = case when p_aprobar then 'aprobada' else 'rechazada' end,
           aprobado_por = public.fn_mi_personal_id(),
           fecha_aprobacion = now(),
           observaciones = case when v_motivo is null then v.observaciones
                                else concat_ws(E'\n', v.observaciones, 'Motivo: ' || v_motivo) end
     where v.id = p_id and v.empresa_id = v_empresa and lower(v.estado) = 'pendiente'
     returning v.id_personal, v.fecha_inicio::date, v.fecha_fin::date into v_personal, v_fi, v_ff;
    v_que := 'vacaciones';
    v_tipo_notif := case when p_aprobar then 'vacacion_aprobada' else 'vacacion_rechazada' end;
  elsif p_tipo = 'ausencia' then
    update public.ausencias a
       set estado = case when p_aprobar then 'Aprobada' else 'Rechazada' end,
           aprobado_por = public.fn_mi_personal_id(),
           fecha_aprobacion = now(),
           observaciones = case when v_motivo is null then a.observaciones
                                else concat_ws(E'\n', a.observaciones, 'Motivo: ' || v_motivo) end
     where a.id = p_id and a.empresa_id = v_empresa and lower(a.estado) = 'pendiente'
     returning a.id_personal, a.fecha_inicio::date, a.fecha_fin::date into v_personal, v_fi, v_ff;
    v_que := 'ausencia';
    v_tipo_notif := case when p_aprobar then 'ausencia_aprobada' else 'ausencia_rechazada' end;
  else
    raise exception 'Tipo de solicitud no válido' using errcode = '22023';
  end if;

  if v_personal is null then
    raise exception 'La solicitud no existe o ya está resuelta' using errcode = 'P0002';
  end if;

  select p.usuario_id into v_usuario from public.tpersonal p where p.id = v_personal;
  if v_usuario is not null and v_usuario <> auth.uid() then
    insert into public.tnotificaciones (
      empresa_id, usuario_destino_id, tipo, titulo, mensaje, entidad_tipo, entidad_id, leida, metadata
    ) values (
      v_empresa, v_usuario, v_tipo_notif,
      case when p_aprobar then 'Solicitud aprobada' else 'Solicitud rechazada' end,
      'Tu solicitud de ' || v_que || ' del ' || to_char(v_fi, 'DD/MM') || ' al ' || to_char(v_ff, 'DD/MM')
        || case when p_aprobar then ' ha sido aprobada.' else ' ha sido rechazada: ' || v_motivo end,
      v_que, p_id::text, false,
      jsonb_build_object('solicitud_id', p_id, 'tipo', p_tipo)
    );
  end if;
end;
$$;

-- ---------------------------------------------------------------------------
-- Fichajes: jornadas sin cerrar e inicios fuera de base pendientes
-- ---------------------------------------------------------------------------
create or replace function public.fn_jp_fichajes()
returns table (
  id uuid, tipo text, personal_id uuid, personal_nombre text, vehiculo_matricula text,
  inicio_at timestamptz, fin_previsto timestamptz, minutos_exceso integer,
  motivo_fuera_base text, distancia_base_m integer, es_propio boolean
)
language plpgsql stable security definer
set search_path to 'public'
as $$
#variable_conflict use_column
declare
  v_empresa uuid := public.fn_jp_exigir_rol();
begin
  return query
  select it.id,
         case when it.estado_validacion = 'pendiente' then 'fuera_base' else 'sin_cerrar' end,
         it.personal_id, it.personal_nombre, it.vehiculo_matricula, it.created_at, it.fin_previsto,
         case when it.fin_previsto is null then null
              else greatest(0, floor(extract(epoch from (now() - it.fin_previsto)) / 60))::int end,
         it.motivo_fuera_base, it.distancia_base_m,
         exists (select 1 from public.tpersonal p where p.id = it.personal_id and p.usuario_id = auth.uid())
    from public.inicios_turno it
   where it.empresa_id = v_empresa
     and it.created_at > now() - interval '7 days'
     and (it.estado_validacion = 'pendiente'
          or (it.fin_turno_at is null and it.fin_previsto is not null and it.fin_previsto < now()))
   order by it.created_at desc;
end;
$$;

-- p_accion: 'aprobar' | 'rechazar' (inicio fuera de base) | 'cerrar' (jornada sin cerrar, a p_hora_salida)
-- Nunca sobre los fichajes propios.
create or replace function public.fn_jp_resolver_fichaje(
  p_inicio_id uuid, p_accion text, p_motivo text, p_hora_salida timestamptz default null)
returns void
language plpgsql security definer
set search_path to 'public'
as $$
declare
  v_empresa uuid := public.fn_jp_exigir_rol();
  v_motivo text := nullif(btrim(coalesce(p_motivo, '')), '');
  v_it public.inicios_turno%rowtype;
  v_usuario uuid;
  v_salida timestamptz;
begin
  select * into v_it from public.inicios_turno where id = p_inicio_id and empresa_id = v_empresa;
  if not found then
    raise exception 'El fichaje no existe' using errcode = 'P0002';
  end if;
  select p.usuario_id into v_usuario from public.tpersonal p where p.id = v_it.personal_id;
  if v_usuario = auth.uid() then
    raise exception 'No puedes corregir tus propios fichajes' using errcode = '42501';
  end if;
  if v_motivo is null and p_accion <> 'aprobar' then
    raise exception 'Indica el motivo' using errcode = '22023';
  end if;

  if p_accion in ('aprobar', 'rechazar') then
    if v_it.estado_validacion <> 'pendiente' then
      raise exception 'Este inicio de turno ya está validado' using errcode = '22023';
    end if;
    -- El aviso al trabajador lo envía fn_inicios_turno_after_validacion
    update public.inicios_turno
       set estado_validacion = case when p_accion = 'aprobar' then 'aprobado' else 'rechazado' end,
           motivo_rechazo = case when p_accion = 'rechazar' then v_motivo else motivo_rechazo end
     where id = p_inicio_id;
    return;
  end if;

  if p_accion <> 'cerrar' then
    raise exception 'Acción no válida' using errcode = '22023';
  end if;
  if v_it.fin_turno_at is not null then
    raise exception 'La jornada ya está cerrada' using errcode = '22023';
  end if;
  v_salida := coalesce(p_hora_salida, v_it.fin_previsto, now());
  if v_salida < v_it.created_at or v_salida > now() then
    raise exception 'La hora de salida debe estar entre la entrada y ahora' using errcode = '22023';
  end if;

  update public.inicios_turno
     set fin_turno_at = now(),
         hora_salida_declarada = v_salida,
         minutos_exceso = case when fin_previsto is null then null
                               else greatest(0, floor(extract(epoch from (v_salida - fin_previsto)) / 60))::int end,
         motivo_exceso = 'olvido_fichar',
         motivo_exceso_detalle = 'Cierre por jefatura: ' || v_motivo
   where id = p_inicio_id;

  -- Fichaje de salida manual si el último registro sigue siendo una entrada
  if (select r.tipo from public.registros_horarios r
       where r.personal_id = v_it.personal_id and coalesce(r.activo, true)
       order by r.fecha_hora desc limit 1) = 'entrada' then
    insert into public.registros_horarios (
      personal_id, tipo, fecha_hora, notas, nombre_personal, estado, es_manual, usuario_manual_id,
      vehiculo_id, vehiculo_matricula, activo, empresa_id
    ) values (
      v_it.personal_id, 'salida', v_salida, 'Cierre por jefatura: ' || v_motivo, v_it.personal_nombre,
      'normal', true, auth.uid(), v_it.vehiculo_id, v_it.vehiculo_matricula, true, v_empresa
    );
  end if;

  if v_usuario is not null then
    insert into public.tnotificaciones (
      empresa_id, usuario_destino_id, tipo, titulo, mensaje, entidad_tipo, entidad_id, leida, metadata
    ) values (
      v_empresa, v_usuario, 'alerta', 'Jornada cerrada por jefatura',
      'Tu jornada se ha cerrado con salida a las '
        || to_char(v_salida at time zone 'Europe/Madrid', 'HH24:MI') || '. Motivo: ' || v_motivo,
      'inicio_turno', p_inicio_id::text, false,
      jsonb_build_object('origen', 'cierre_jefatura', 'inicio_turno_id', p_inicio_id)
    );
  end if;
end;
$$;

-- ---------------------------------------------------------------------------
-- Cuadrante del día: turnos por franja y cobertura frente a dotaciones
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
             t."nombrePersonal" as nombre, t."categoriaPersonal" as categoria,
             t."horaInicio" as hora_inicio, t."horaFin" as hora_fin, v.matricula,
             exists (
               select 1 from public.vacaciones x
                where x.id_personal::text = t."idPersonal" and lower(x.estado) = 'aprobada'
                  and coalesce(x.activo, true) and p_fecha between x.fecha_inicio::date and x.fecha_fin::date
               union all
               select 1 from public.ausencias x
                where x.id_personal::text = t."idPersonal" and lower(x.estado) = 'aprobada'
                  and coalesce(x.activo, true) and p_fecha between x.fecha_inicio::date and x.fecha_fin::date
             ) as ausente
        from public.turnos t
        left join public.tvehiculos v on v.id::text = t."idVehiculo"
       where t.empresa_id = v_empresa and coalesce(t.activo, true)
         and (t."fechaInicio" at time zone 'Europe/Madrid')::date = p_fecha
    ),
    requerido as (
      select public.fn_jp_franja(pt.tipo_turno, pt.hora_inicio::text) as franja,
             sum(d.cantidad_unidades)::int as total
        from public.dotaciones d
        left join public.plantillas_turnos pt on pt.id = d.plantilla_turno_id
       where d.empresa_id = v_empresa and coalesce(d.activo, true)
         and d.fecha_inicio <= p_fecha and (d.fecha_fin is null or d.fecha_fin >= p_fecha)
         and case v_dow when 1 then d.aplica_lunes when 2 then d.aplica_martes when 3 then d.aplica_miercoles
                        when 4 then d.aplica_jueves when 5 then d.aplica_viernes when 6 then d.aplica_sabado
                        else d.aplica_domingo end
       group by 1
    ),
    franjas as (select unnest(array['manana', 'tarde', 'noche']) as franja)
    select coalesce(jsonb_agg(jsonb_build_object(
             'franja', f.franja,
             'requerido', coalesce(r.total, 0),
             'cubierto', (select count(*) from turnos_dia td where td.franja = f.franja and not td.ausente),
             'turnos', coalesce((select jsonb_agg(to_jsonb(td) - 'franja' order by td.hora_inicio, td.nombre)
                                   from turnos_dia td where td.franja = f.franja), '[]'::jsonb)
           ) order by array_position(array['manana', 'tarde', 'noche'], f.franja)), '[]'::jsonb)
      from franjas f
      left join requerido r on r.franja = f.franja
  );
end;
$$;

-- ---------------------------------------------------------------------------
-- Resumen de Inicio
-- ---------------------------------------------------------------------------
create or replace function public.fn_jp_resumen()
returns jsonb
language plpgsql stable security definer
set search_path to 'public'
as $$
#variable_conflict use_column
declare
  v_empresa uuid := public.fn_jp_exigir_rol();
  v_hoy date := (now() at time zone 'Europe/Madrid')::date;
  v_estados jsonb;
  v_cobertura jsonb := public.fn_jp_cuadrante(v_hoy);
  v_fichajes jsonb;
begin
  select jsonb_build_object(
           'fichados', count(*) filter (where e.estado = 'en_turno'),
           'ausentes', count(*) filter (where e.estado = 'ausente'))
    into v_estados from public.fn_jp_estado_personal() e;

  select coalesce(jsonb_agg(to_jsonb(f)), '[]'::jsonb) into v_fichajes
    from (select * from public.fn_jp_fichajes() limit 5) f;

  return jsonb_build_object(
    'pendientes', (select count(*) from public.vacaciones v where v.empresa_id = v_empresa
                    and coalesce(v.activo, true) and lower(v.estado) = 'pendiente')
                + (select count(*) from public.ausencias a where a.empresa_id = v_empresa
                    and coalesce(a.activo, true) and lower(a.estado) = 'pendiente'),
    'fichados', v_estados -> 'fichados',
    'ausentes', v_estados -> 'ausentes',
    'huecos', (select coalesce(sum(greatest(0, (c ->> 'requerido')::int - (c ->> 'cubierto')::int)), 0)
                 from jsonb_array_elements(v_cobertura) c),
    'cobertura', v_cobertura,
    'fichajes', v_fichajes,
    'solicitudes', (select coalesce(jsonb_agg(to_jsonb(s)), '[]'::jsonb)
                      from (select * from public.fn_jp_solicitudes('pendiente') limit 3) s),
    'documentos', (select coalesce(jsonb_agg(jsonb_build_object(
                      'personal_nombre', trim(p.nombre || ' ' || coalesce(p.apellidos, '')),
                      'documento', coalesce(d.nombre, d.tipo), 'fecha_caducidad', d.fecha_caducidad)
                      order by d.fecha_caducidad), '[]'::jsonb)
                     from public.tdocumentos_personal d
                     join public.tpersonal p on p.id = d.personal_id
                    where d.empresa_id = v_empresa and coalesce(p.activo, true)
                      and d.fecha_caducidad between v_hoy - 30 and v_hoy + 7)
  );
end;
$$;

-- Ficha de un trabajador: últimos fichajes y documentos (los saldos salen de fn_saldos_ausencia)
create or replace function public.fn_jp_ficha_personal(p_personal_id uuid)
returns jsonb
language plpgsql stable security definer
set search_path to 'public'
as $$
#variable_conflict use_column
declare
  v_empresa uuid := public.fn_jp_exigir_rol();
begin
  if not exists (select 1 from public.tpersonal where id = p_personal_id and empresa_id = v_empresa) then
    raise exception 'Trabajador no encontrado' using errcode = 'P0002';
  end if;
  return jsonb_build_object(
    'fichajes', (select coalesce(jsonb_agg(jsonb_build_object(
                   'tipo', r.tipo, 'fecha_hora', r.fecha_hora, 'matricula', r.vehiculo_matricula,
                   'manual', coalesce(r.es_manual, false)) order by r.fecha_hora desc), '[]'::jsonb)
                   from (select * from public.registros_horarios
                          where personal_id = p_personal_id and coalesce(activo, true)
                          order by fecha_hora desc limit 10) r),
    'documentos', (select coalesce(jsonb_agg(jsonb_build_object(
                     'documento', coalesce(d.nombre, d.tipo), 'fecha_caducidad', d.fecha_caducidad)
                     order by d.fecha_caducidad nulls last), '[]'::jsonb)
                     from public.tdocumentos_personal d where d.personal_id = p_personal_id)
  );
end;
$$;

do $$
declare f text;
begin
  foreach f in array array[
    'fn_jp_exigir_rol()', 'fn_jp_estado_personal()', 'fn_jp_solicitudes(text)',
    'fn_jp_resolver_solicitud(text, uuid, boolean, text)', 'fn_jp_fichajes()',
    'fn_jp_resolver_fichaje(uuid, text, text, timestamptz)', 'fn_jp_cuadrante(date)',
    'fn_jp_resumen()', 'fn_jp_ficha_personal(uuid)']
  loop
    execute format('revoke all on function public.%s from public, anon', f);
    execute format('grant execute on function public.%s to authenticated', f);
  end loop;
end
$$;
