-- =============================================================================
-- Importación del cuadrante mensual desde Excel (F1)
-- Plan: apps/web/docs/plans/importar_cuadrante_mensual.md
-- =============================================================================

-- 1. Códigos cortos del cuadrante ---------------------------------------------
alter table public.plantillas_turnos add column if not exists codigo text;
alter table public.tipos_ausencia add column if not exists codigo text;

create unique index if not exists plantillas_turnos_empresa_codigo_uq
  on public.plantillas_turnos (empresa_id, upper(codigo))
  where codigo is not null and activo;

create unique index if not exists tipos_ausencia_empresa_codigo_uq
  on public.tipos_ausencia (empresa_id, upper(codigo))
  where codigo is not null and activo;

comment on column public.plantillas_turnos.codigo is 'Código corto en la hoja del cuadrante (M, T, N, 7, 24…)';
comment on column public.tipos_ausencia.codigo is 'Código corto en la hoja del cuadrante (BJ, V, AP…)';

-- 2. Historial de importaciones ------------------------------------------------
create table if not exists public.importaciones_cuadrante (
  id uuid primary key default gen_random_uuid(),
  empresa_id uuid not null references public.empresas(id),
  anio int not null check (anio between 2000 and 2100),
  mes int not null check (mes between 1 and 12),
  archivo_nombre text,
  hoja text,
  num_personas int not null default 0,
  num_turnos int not null default 0,
  num_ausencias int not null default 0,
  num_turnos_sustituidos int not null default 0,
  estado text not null default 'aplicada' check (estado in ('aplicada', 'deshecha')),
  created_by uuid default auth.uid(),
  created_at timestamptz not null default now(),
  deshecha_por uuid,
  deshecha_at timestamptz,
  secuencia bigint generated always as identity
);

create index if not exists importaciones_cuadrante_empresa_mes_idx
  on public.importaciones_cuadrante (empresa_id, anio, mes);

alter table public.importaciones_cuadrante enable row level security;

create policy p_empresa on public.importaciones_cuadrante as restrictive for all to authenticated
  using (empresa_id = (select public.fn_mi_empresa_id()))
  with check (empresa_id = (select public.fn_mi_empresa_id()));

create policy importaciones_cuadrante_select on public.importaciones_cuadrante for select to authenticated
  using (public.fn_rol_en(array['admin', 'jefe_personal', 'jefe_trafico', 'coordinador']));

create trigger trg_00_empresa before insert on public.importaciones_cuadrante
  for each row execute function public.fn_set_empresa_id();

-- 3. Alias de nombres de la hoja → ficha de personal ---------------------------
create table if not exists public.personal_alias_importacion (
  id uuid primary key default gen_random_uuid(),
  empresa_id uuid not null references public.empresas(id),
  alias_normalizado text not null,
  id_personal uuid not null references public.tpersonal(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint personal_alias_importacion_empresa_alias_key unique (empresa_id, alias_normalizado)
);

alter table public.personal_alias_importacion enable row level security;

create policy p_empresa on public.personal_alias_importacion as restrictive for all to authenticated
  using (empresa_id = (select public.fn_mi_empresa_id()))
  with check (empresa_id = (select public.fn_mi_empresa_id()));

create policy personal_alias_importacion_select on public.personal_alias_importacion for select to authenticated
  using (public.fn_rol_en(array['admin', 'jefe_personal', 'jefe_trafico', 'coordinador']));

create policy personal_alias_importacion_delete on public.personal_alias_importacion for delete to authenticated
  using (public.fn_rol_en(array['admin', 'jefe_personal', 'jefe_trafico', 'coordinador']));

create trigger trg_00_empresa before insert on public.personal_alias_importacion
  for each row execute function public.fn_set_empresa_id('tpersonal', 'id_personal');

-- 4. Trazabilidad en turnos y ausencias ----------------------------------------
alter table public.turnos
  add column if not exists id_importacion uuid references public.importaciones_cuadrante(id),
  add column if not exists sustituido_por_importacion uuid references public.importaciones_cuadrante(id);

alter table public.ausencias
  add column if not exists id_importacion uuid references public.importaciones_cuadrante(id),
  add column if not exists sustituido_por_importacion uuid references public.importaciones_cuadrante(id),
  add column if not exists anio_imputacion int check (anio_imputacion is null or anio_imputacion between 2000 and 2100);

comment on column public.ausencias.anio_imputacion is
  'Año del cupo al que se descuenta (celdas 2026/2027 del cuadrante). Null = año de la fecha';

create index if not exists turnos_id_importacion_idx on public.turnos (id_importacion) where id_importacion is not null;
create index if not exists turnos_sustituido_idx on public.turnos (sustituido_por_importacion)
  where sustituido_por_importacion is not null;
create index if not exists ausencias_id_importacion_idx on public.ausencias (id_importacion) where id_importacion is not null;
create index if not exists ausencias_sustituido_idx on public.ausencias (sustituido_por_importacion)
  where sustituido_por_importacion is not null;

-- 5. Saldos: respetar anio_imputacion ------------------------------------------
create or replace function public.fn_saldos_ausencia(p_personal_id uuid default null::uuid, p_anio integer default null::integer)
 returns table(id_tipo_ausencia uuid, nombre text, es_vacaciones boolean, dias_totales integer, dias_aprobados integer,
               dias_pendientes integer, dias_disponibles integer, ajustado boolean, computo_dias text)
 language sql
 stable
 set search_path to 'public'
as $function$
  with params as (
    select p.id as pid, p.empresa_id as emp,
           coalesce(p_anio, extract(year from (now() at time zone 'Europe/Madrid'))::int) as anio
      from public.tpersonal p
     where p.id = coalesce(p_personal_id, public.fn_mi_personal_id())
  ),
  rango as (
    select pid, emp, anio, make_date(anio, 1, 1) as ini, make_date(anio, 12, 31) as fin from params
  ),
  tipos as (
    select t.id, t.nombre::text as nombre, lower(t.nombre) = 'vacaciones' as es_vac,
           coalesce(c.dias, t.dias_anuales) as total, c.id is not null as ajustado,
           t.computo_dias as computo
      from public.tipos_ausencia t
      cross join rango r
      left join public.cupos_ausencia_personal c
        on c.id_tipo_ausencia = t.id and c.id_personal = r.pid and c.anio = r.anio
     where t.activo and t.empresa_id = r.emp and coalesce(c.dias, t.dias_anuales) is not null
  ),
  solicitudes as (
    -- Sin año de imputación: días que caen dentro del año
    select t.id as tipo_id, lower(a.estado) as estado,
           public.fn_dias_computables(greatest(a.fecha_inicio::date, r.ini), least(a.fecha_fin::date, r.fin),
                                      t.computo, r.emp) as dias
      from public.ausencias a
      join tipos t on t.id = a.id_tipo_ausencia
      cross join rango r
     where a.id_personal = r.pid and a.activo and a.anio_imputacion is null
       and a.fecha_inicio::date <= r.fin and a.fecha_fin::date >= r.ini
    union all
    -- Con año de imputación: todos sus días cuentan para ese año
    select t.id, lower(a.estado),
           public.fn_dias_computables(a.fecha_inicio::date, a.fecha_fin::date, t.computo, r.emp)
      from public.ausencias a
      join tipos t on t.id = a.id_tipo_ausencia
      cross join rango r
     where a.id_personal = r.pid and a.activo and a.anio_imputacion = r.anio
    union all
    select t.id, lower(v.estado),
           public.fn_dias_computables(greatest(v.fecha_inicio::date, r.ini), least(v.fecha_fin::date, r.fin),
                                      t.computo, r.emp)
      from public.vacaciones v
      join tipos t on t.es_vac
      cross join rango r
     where v.id_personal = r.pid and v.activo
       and v.fecha_inicio::date <= r.fin and v.fecha_fin::date >= r.ini
  )
  select t.id, t.nombre, t.es_vac, t.total,
         coalesce(sum(s.dias) filter (where s.estado = 'aprobada'), 0)::int,
         coalesce(sum(s.dias) filter (where s.estado = 'pendiente'), 0)::int,
         (t.total - coalesce(sum(s.dias) filter (where s.estado in ('aprobada', 'pendiente')), 0))::int,
         t.ajustado,
         t.computo
    from tipos t
    left join solicitudes s on s.tipo_id = t.id
   group by t.id, t.nombre, t.es_vac, t.total, t.ajustado, t.computo
   order by t.es_vac desc, t.nombre;
$function$;

-- 6. RPC: importar un mes -------------------------------------------------------
-- p_turnos:    [{id_personal, fecha 'YYYY-MM-DD', plantilla_id}]
-- p_ausencias: [{id_personal, id_tipo_ausencia, fecha_inicio, fecha_fin, anio_imputacion?}]
-- p_alias:     [{alias, id_personal}]
-- Las horas salen de la plantilla. Todos los turnos empiezan el día marcado.
create or replace function public.fn_importar_cuadrante(
  p_anio int,
  p_mes int,
  p_archivo text,
  p_hoja text,
  p_personal uuid[],
  p_turnos jsonb,
  p_ausencias jsonb,
  p_alias jsonb default '[]'::jsonb
) returns jsonb
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_emp uuid := public.fn_mi_empresa_id();
  v_ini date;
  v_fin date;
  v_id uuid;
  v_turnos int;
  v_ausencias int;
  v_sustituidos int;
begin
  if not public.fn_rol_en(array['admin', 'jefe_personal', 'jefe_trafico', 'coordinador']) then
    raise exception 'No tienes permiso para importar el cuadrante' using errcode = '42501';
  end if;
  if v_emp is null then
    raise exception 'Usuario sin empresa activa' using errcode = '42501';
  end if;
  if p_mes not between 1 and 12 or p_anio not between 2000 and 2100 then
    raise exception 'Mes o año no válidos';
  end if;
  if coalesce(cardinality(p_personal), 0) = 0 then
    raise exception 'La importación no tiene personas';
  end if;

  v_ini := make_date(p_anio, p_mes, 1);
  v_fin := (v_ini + interval '1 month' - interval '1 day')::date;

  -- Validaciones de pertenencia a la empresa
  if exists (select 1 from unnest(p_personal) u(pid)
              left join public.tpersonal tp on tp.id = u.pid and tp.empresa_id = v_emp
             where tp.id is null) then
    raise exception 'Hay personas que no pertenecen a tu empresa';
  end if;

  if exists (select 1 from jsonb_to_recordset(coalesce(p_turnos, '[]')) x(id_personal uuid, fecha date, plantilla_id uuid)
              left join public.plantillas_turnos p on p.id = x.plantilla_id and p.empresa_id = v_emp
             where p.id is null or x.id_personal is null or x.fecha is null
                or not (x.id_personal = any(p_personal)) or x.fecha not between v_ini and v_fin) then
    raise exception 'Hay turnos con plantilla, persona o fecha no válidas';
  end if;

  if exists (select 1 from jsonb_to_recordset(coalesce(p_ausencias, '[]'))
                      x(id_personal uuid, id_tipo_ausencia uuid, fecha_inicio date, fecha_fin date)
              left join public.tipos_ausencia t on t.id = x.id_tipo_ausencia and t.empresa_id = v_emp
             where t.id is null or x.id_personal is null or x.fecha_inicio is null or x.fecha_fin is null
                or not (x.id_personal = any(p_personal))
                or x.fecha_inicio < v_ini or x.fecha_fin > v_fin or x.fecha_fin < x.fecha_inicio) then
    raise exception 'Hay ausencias con tipo, persona o fechas no válidas';
  end if;

  insert into public.importaciones_cuadrante (empresa_id, anio, mes, archivo_nombre, hoja, num_personas)
  values (v_emp, p_anio, p_mes, p_archivo, p_hoja, cardinality(p_personal))
  returning id into v_id;

  -- Sustituir turnos de coordinación de esas personas en el mes (los de la app no se tocan)
  update public.turnos t
     set activo = false, sustituido_por_importacion = v_id
   where t.empresa_id = v_emp and t.activo and t.origen = 'cuadrante'
     and t."idPersonal" = any(select u::text from unnest(p_personal) u)
     and (t."fechaInicio" at time zone 'Europe/Madrid')::date between v_ini and v_fin;
  get diagnostics v_sustituidos = row_count;

  -- Sustituir ausencias de importaciones anteriores del mismo mes (las registradas a mano no se tocan)
  update public.ausencias a
     set activo = false, sustituido_por_importacion = v_id
   where a.empresa_id = v_emp and a.activo
     and a.id_personal = any(p_personal)
     and a.id_importacion in (select i.id from public.importaciones_cuadrante i
                               where i.empresa_id = v_emp and i.anio = p_anio and i.mes = p_mes and i.id <> v_id);

  insert into public.turnos ("idPersonal", "nombrePersonal", "tipoTurno", "fechaInicio", "fechaFin",
                             "horaInicio", "horaFin", origen, validado, activo, empresa_id, id_importacion)
  select x.id_personal::text,
         upper(trim(tp.nombre || ' ' || coalesce(tp.apellidos, ''))),
         case lower(p.tipo_turno) when 'mañana' then 'manana' when 'manana' then 'manana'
                                  when 'tarde' then 'tarde' when 'noche' then 'noche' else 'personalizado' end,
         (x.fecha + p.hora_inicio) at time zone 'Europe/Madrid',
         ((x.fecha + case when p.hora_fin <= p.hora_inicio then 1 else 0 end) + p.hora_fin) at time zone 'Europe/Madrid',
         to_char(p.hora_inicio, 'HH24:MI'),
         to_char(p.hora_fin, 'HH24:MI'),
         'cuadrante', true, true, v_emp, v_id
    from jsonb_to_recordset(coalesce(p_turnos, '[]')) x(id_personal uuid, fecha date, plantilla_id uuid)
    join public.plantillas_turnos p on p.id = x.plantilla_id
    join public.tpersonal tp on tp.id = x.id_personal;
  get diagnostics v_turnos = row_count;

  insert into public.ausencias (id_personal, id_tipo_ausencia, fecha_inicio, fecha_fin, motivo, estado,
                                fecha_aprobacion, activo, empresa_id, id_importacion, anio_imputacion)
  select x.id_personal, x.id_tipo_ausencia,
         x.fecha_inicio::timestamp at time zone 'UTC',
         x.fecha_fin::timestamp at time zone 'UTC',
         'Importado del cuadrante', 'Aprobada', now(), true, v_emp, v_id, x.anio_imputacion
    from jsonb_to_recordset(coalesce(p_ausencias, '[]'))
         x(id_personal uuid, id_tipo_ausencia uuid, fecha_inicio date, fecha_fin date, anio_imputacion int);
  get diagnostics v_ausencias = row_count;

  -- Recordar alias de nombres para el mes siguiente
  insert into public.personal_alias_importacion (empresa_id, alias_normalizado, id_personal)
  select v_emp, upper(trim(x.alias)), x.id_personal
    from jsonb_to_recordset(coalesce(p_alias, '[]')) x(alias text, id_personal uuid)
    join public.tpersonal tp on tp.id = x.id_personal and tp.empresa_id = v_emp
   where coalesce(trim(x.alias), '') <> ''
  on conflict (empresa_id, alias_normalizado)
  do update set id_personal = excluded.id_personal, updated_at = now();

  update public.importaciones_cuadrante
     set num_turnos = v_turnos, num_ausencias = v_ausencias, num_turnos_sustituidos = v_sustituidos
   where id = v_id;

  return jsonb_build_object('id', v_id, 'turnos', v_turnos, 'ausencias', v_ausencias,
                            'turnos_sustituidos', v_sustituidos);
end;
$function$;

-- 7. RPC: deshacer una importación ---------------------------------------------
-- Solo la última importación aplicada del mes. Desactiva lo importado y reactiva lo sustituido.
create or replace function public.fn_deshacer_importacion_cuadrante(p_importacion_id uuid)
returns void
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_emp uuid := public.fn_mi_empresa_id();
  v_imp public.importaciones_cuadrante;
begin
  if not public.fn_rol_en(array['admin', 'jefe_personal', 'jefe_trafico', 'coordinador']) then
    raise exception 'No tienes permiso para deshacer importaciones' using errcode = '42501';
  end if;

  select * into v_imp from public.importaciones_cuadrante
   where id = p_importacion_id and empresa_id = v_emp
   for update;

  if v_imp.id is null then
    raise exception 'Importación no encontrada';
  end if;
  if v_imp.estado <> 'aplicada' then
    raise exception 'Esta importación ya está deshecha';
  end if;
  if exists (select 1 from public.importaciones_cuadrante i
              where i.empresa_id = v_emp and i.anio = v_imp.anio and i.mes = v_imp.mes
                and i.estado = 'aplicada' and i.secuencia > v_imp.secuencia) then
    raise exception 'Hay una importación posterior del mismo mes: deshaz primero esa';
  end if;

  update public.turnos set activo = false where id_importacion = v_imp.id and empresa_id = v_emp;
  update public.ausencias set activo = false where id_importacion = v_imp.id and empresa_id = v_emp;

  update public.turnos set activo = true, sustituido_por_importacion = null
   where sustituido_por_importacion = v_imp.id and empresa_id = v_emp;
  update public.ausencias set activo = true, sustituido_por_importacion = null
   where sustituido_por_importacion = v_imp.id and empresa_id = v_emp;

  update public.importaciones_cuadrante
     set estado = 'deshecha', deshecha_por = auth.uid(), deshecha_at = now()
   where id = v_imp.id;
end;
$function$;

revoke all on function public.fn_importar_cuadrante(int, int, text, text, uuid[], jsonb, jsonb, jsonb) from public, anon;
grant execute on function public.fn_importar_cuadrante(int, int, text, text, uuid[], jsonb, jsonb, jsonb) to authenticated;
revoke all on function public.fn_deshacer_importacion_cuadrante(uuid) from public, anon;
grant execute on function public.fn_deshacer_importacion_cuadrante(uuid) to authenticated;

-- 8. Datos: códigos y plantillas que faltan (todas las empresas) ---------------
update public.plantillas_turnos set codigo = 'M'
 where codigo is null and activo and nombre = 'Turno Mañana' and hora_inicio = '07:00' and hora_fin = '15:00';
update public.plantillas_turnos set codigo = 'T'
 where codigo is null and activo and nombre = 'Turno Tarde' and hora_inicio = '15:00' and hora_fin = '23:00';
update public.plantillas_turnos set codigo = 'N'
 where codigo is null and activo and nombre = 'Turno Noche' and hora_inicio = '23:00' and hora_fin = '07:00';

insert into public.plantillas_turnos (empresa_id, nombre, descripcion, hora_inicio, hora_fin, tipo_turno, color, activo, codigo)
select e.empresa_id, n.nombre, 'Código de cuadrante ' || n.codigo, n.ini, n.fin, n.tipo, n.color, true, n.codigo
  from (select distinct empresa_id from public.plantillas_turnos) e
 cross join (values
   ('7',   'Turno 7 a 15',          time '07:00', time '15:00', 'mañana',  '#1E40AF'),
   ('8',   'Turno 8 a 15',          time '08:00', time '15:00', 'mañana',  '#3B82F6'),
   ('13',  'Turno 13 a 22',         time '13:00', time '22:00', 'continuo', '#059669'),
   ('22',  'Turno 22 a 7',          time '22:00', time '07:00', 'noche',   '#374151'),
   ('6',   'Turno noche 23 a 6',    time '23:00', time '06:00', 'noche',   '#4B5563'),
   ('15',  'Turno 15h (7 a 22)',    time '07:00', time '22:00', 'continuo', '#D97706'),
   ('M/T', 'Turno mañana y tarde',  time '07:00', time '22:00', 'continuo', '#B45309'),
   ('18',  'Turno 18h (13 a 7)',    time '13:00', time '07:00', 'continuo', '#EA580C'),
   ('24',  'Turno 24h (7 a 7)',     time '07:00', time '07:00', 'continuo', '#DC2626')
 ) as n(codigo, nombre, ini, fin, tipo, color)
 where not exists (select 1 from public.plantillas_turnos p
                    where p.empresa_id = e.empresa_id and p.activo and upper(p.codigo) = upper(n.codigo));

update public.tipos_ausencia set codigo = 'BJ' where codigo is null and activo and nombre = 'Baja Médica';
update public.tipos_ausencia set codigo = 'V'  where codigo is null and activo and nombre = 'Vacaciones';
update public.tipos_ausencia set codigo = 'AP' where codigo is null and activo and nombre = 'Asuntos Propios';
