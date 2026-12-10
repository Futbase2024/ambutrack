-- =====================================================================================
-- Módulo ITS (Inspección Técnico-Sanitaria del vehículo)
-- Plan: docs/plans/rol_responsable_farmacia_its.md (§5)
--
-- - Intervalo configurable por vehículo (tvehiculos.its_intervalo_meses, por defecto 24)
-- - Histórico en vehiculo_its; estado actual en v_its_estado_vehiculo
-- - ITS vencida o desfavorable → vehículo no asignable (el admin puede forzar).
--   Un vehículo sin ITS registrada avisa pero no se bloquea.
-- - Avisos a 30 días, 7 días y al caducar (y cada día que siga vencida) para
--   admin, jefe_mantenimiento y responsable_farmacia
-- Requiere 20261211100000_rol_responsable_farmacia.sql
-- =====================================================================================

-- -------------------------------------------------------------------------------------
-- 1. Intervalo por vehículo
-- -------------------------------------------------------------------------------------
alter table public.tvehiculos add column if not exists its_intervalo_meses smallint not null default 24;
alter table public.tvehiculos drop constraint if exists tvehiculos_its_intervalo_meses_check;
alter table public.tvehiculos add constraint tvehiculos_its_intervalo_meses_check
  check (its_intervalo_meses between 1 and 120);

-- -------------------------------------------------------------------------------------
-- 2. Tabla
-- -------------------------------------------------------------------------------------
create table if not exists public.vehiculo_its (
  id                    uuid primary key default gen_random_uuid(),
  empresa_id            uuid not null,
  vehiculo_id           uuid not null references public.tvehiculos(id) on delete cascade,
  fecha_inspeccion      date not null,
  resultado             text not null
                        check (resultado in ('favorable', 'favorable_con_deficiencias', 'desfavorable')),
  entidad_certificadora text not null check (btrim(entidad_certificadora) <> ''),
  numero_certificado    text,
  documento_path        text,
  fecha_vencimiento     date,
  deficiencias          jsonb not null default '[]'::jsonb check (jsonb_typeof(deficiencias) = 'array'),
  observaciones         text,
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now(),
  created_by            uuid default auth.uid(),
  updated_by            uuid default auth.uid(),
  constraint vehiculo_its_desfavorable_sin_vencimiento
    check (resultado <> 'desfavorable' or fecha_vencimiento is null),
  constraint vehiculo_its_vencimiento_posterior
    check (fecha_vencimiento is null or fecha_vencimiento > fecha_inspeccion)
);

create index if not exists vehiculo_its_vehiculo_fecha_idx
  on public.vehiculo_its (vehiculo_id, fecha_inspeccion desc, created_at desc);
create index if not exists vehiculo_its_empresa_idx on public.vehiculo_its (empresa_id);

create trigger trg_00_empresa before insert on public.vehiculo_its
  for each row execute function public.fn_set_empresa_id('tvehiculos', 'vehiculo_id');

-- Fecha de vencimiento calculada (si no viene) y sellos de auditoría
create or replace function public.fn_vehiculo_its_antes()
returns trigger
language plpgsql
set search_path to 'public'
as $function$
declare
  v_meses smallint;
begin
  if new.resultado = 'desfavorable' then
    new.fecha_vencimiento := null;
  elsif new.fecha_vencimiento is null then
    select its_intervalo_meses into v_meses from tvehiculos where id = new.vehiculo_id;
    new.fecha_vencimiento := (new.fecha_inspeccion + make_interval(months => coalesce(v_meses, 24)))::date;
  end if;
  new.entidad_certificadora := btrim(new.entidad_certificadora);
  new.numero_certificado := nullif(btrim(new.numero_certificado), '');
  if tg_op = 'UPDATE' then
    new.created_at := old.created_at;
    new.created_by := old.created_by;
    new.updated_at := now();
    new.updated_by := coalesce(auth.uid(), new.updated_by);
  end if;
  return new;
end;
$function$;

create trigger trg_vehiculo_its_antes before insert or update on public.vehiculo_its
  for each row execute function public.fn_vehiculo_its_antes();

create trigger trg_audit_vehiculo_its after insert or delete or update on public.vehiculo_its
  for each row execute function public.fn_audit_row();

-- -------------------------------------------------------------------------------------
-- 3. RLS
-- -------------------------------------------------------------------------------------
alter table public.vehiculo_its enable row level security;

create policy p_empresa on public.vehiculo_its as restrictive for all to authenticated
  using (empresa_id = (select public.fn_mi_empresa_id()))
  with check (empresa_id = (select public.fn_mi_empresa_id()));

create policy vehiculo_its_select on public.vehiculo_its for select to authenticated
  using (true);
create policy vehiculo_its_insert on public.vehiculo_its for insert to authenticated
  with check (public.fn_rol_en(array['admin', 'jefe_mantenimiento', 'responsable_farmacia']));
create policy vehiculo_its_update on public.vehiculo_its for update to authenticated
  using (public.fn_rol_en(array['admin', 'jefe_mantenimiento', 'responsable_farmacia']))
  with check (public.fn_rol_en(array['admin', 'jefe_mantenimiento', 'responsable_farmacia']));
create policy vehiculo_its_delete on public.vehiculo_its for delete to authenticated
  using (public.fn_rol_en(array['admin']));

grant select, insert, update, delete on public.vehiculo_its to authenticated;

-- -------------------------------------------------------------------------------------
-- 4. Estado actual por vehículo
--    sin_its · vigente · proxima (≤30 d) · critica (≤7 d) · caducada · desfavorable
-- -------------------------------------------------------------------------------------
create or replace view public.v_its_estado_vehiculo with (security_invoker = true) as
with ultima as (
  select distinct on (i.vehiculo_id) i.*
    from public.vehiculo_its i
   order by i.vehiculo_id, i.fecha_inspeccion desc, i.created_at desc
), hoy as (
  select (now() at time zone 'Europe/Madrid')::date as d
)
select v.id                        as vehiculo_id,
       v.empresa_id,
       v.matricula,
       v.marca,
       v.modelo,
       v.estado                    as estado_vehiculo,
       v.its_intervalo_meses,
       u.id                        as its_id,
       u.fecha_inspeccion,
       u.resultado,
       u.entidad_certificadora,
       u.numero_certificado,
       u.documento_path,
       u.fecha_vencimiento,
       (u.fecha_vencimiento - hoy.d) as dias_restantes,
       coalesce((select count(*) from jsonb_array_elements(u.deficiencias) as def(item)
                  where coalesce((def.item ->> 'subsanada')::boolean, false) = false), 0)::int
                                   as deficiencias_pendientes,
       case
         when u.id is null                    then 'sin_its'
         when u.resultado = 'desfavorable'    then 'desfavorable'
         when u.fecha_vencimiento < hoy.d     then 'caducada'
         when u.fecha_vencimiento <= hoy.d + 7  then 'critica'
         when u.fecha_vencimiento <= hoy.d + 30 then 'proxima'
         else 'vigente'
       end                         as estado
  from public.tvehiculos v
  cross join hoy
  left join ultima u on u.vehiculo_id = v.id
 where coalesce(v.estado, '') <> 'baja';

grant select on public.v_its_estado_vehiculo to authenticated;

-- -------------------------------------------------------------------------------------
-- 5. Bloqueo de asignación
-- -------------------------------------------------------------------------------------
create or replace function public.fn_vehiculo_its_bloqueado(p_vehiculo uuid, p_fecha date default null)
returns boolean
language sql
stable security definer
set search_path to 'public'
as $function$
  select coalesce((
    select i.resultado = 'desfavorable'
           or i.fecha_vencimiento < coalesce(p_fecha, (now() at time zone 'Europe/Madrid')::date)
      from public.vehiculo_its i
     where i.vehiculo_id = p_vehiculo
       and i.empresa_id = public.fn_mi_empresa_id()
     order by i.fecha_inspeccion desc, i.created_at desc
     limit 1), false)
$function$;

revoke all on function public.fn_vehiculo_its_bloqueado(uuid, date) from public, anon;
grant execute on function public.fn_vehiculo_its_bloqueado(uuid, date) to authenticated, service_role;

-- Trigger genérico: tg_argv[0] = columna del vehículo, tg_argv[1] = columna de la fecha.
-- Solo actúa con usuarios de la app (authenticated); los procesos internos (cron) no se bloquean.
-- Sin SECURITY DEFINER a propósito: current_user debe ser el rol de la sesión.
create or replace function public.fn_exigir_its_vigente()
returns trigger
language plpgsql
set search_path to 'public'
as $function$
declare
  v_vehiculo uuid := (to_jsonb(new) ->> tg_argv[0])::uuid;
  v_fecha    date := coalesce((to_jsonb(new) ->> tg_argv[1])::date, (now() at time zone 'Europe/Madrid')::date);
  v_matricula text;
begin
  if current_user <> 'authenticated' or v_vehiculo is null then
    return new;
  end if;
  if tg_op = 'UPDATE'
     and (to_jsonb(old) ->> tg_argv[0]) is not distinct from (to_jsonb(new) ->> tg_argv[0])
     and (to_jsonb(old) ->> tg_argv[1]) is not distinct from (to_jsonb(new) ->> tg_argv[1]) then
    return new;
  end if;
  if not public.fn_vehiculo_its_bloqueado(v_vehiculo, v_fecha) then
    return new;
  end if;
  if public.fn_rol_en(array['admin']) then
    raise notice 'ITS: asignación forzada por administración del vehículo % (fecha %)', v_vehiculo, v_fecha;
    return new;
  end if;
  select matricula into v_matricula from tvehiculos where id = v_vehiculo;
  raise exception 'El vehículo % tiene la ITS caducada o desfavorable y no se puede asignar. Solo administración puede forzarlo.',
    coalesce(v_matricula, v_vehiculo::text) using errcode = '42501';
end;
$function$;

create trigger trg_its_vigente before insert or update of id_vehiculo, fecha on public.traslados
  for each row execute function public.fn_exigir_its_vigente('id_vehiculo', 'fecha');
create trigger trg_its_vigente before insert or update of id_vehiculo, fecha on public.cuadrante_asignaciones
  for each row execute function public.fn_exigir_its_vigente('id_vehiculo', 'fecha');
create trigger trg_its_vigente before insert or update of vehiculo_id, fecha on public.asignaciones_vehiculos_turnos
  for each row execute function public.fn_exigir_its_vigente('vehiculo_id', 'fecha');

-- -------------------------------------------------------------------------------------
-- 6. Avisos de vencimiento: hitos ya notificados (uso interno)
-- -------------------------------------------------------------------------------------
create table if not exists public.vehiculo_its_avisos (
  id          uuid primary key default gen_random_uuid(),
  empresa_id  uuid not null,
  vehiculo_id uuid not null references public.tvehiculos(id) on delete cascade,
  clave       text not null unique,
  created_at  timestamptz not null default now()
);

create trigger trg_00_empresa before insert on public.vehiculo_its_avisos
  for each row execute function public.fn_set_empresa_id('tvehiculos', 'vehiculo_id');

alter table public.vehiculo_its_avisos enable row level security;
create policy p_empresa on public.vehiculo_its_avisos as restrictive for all to authenticated
  using (empresa_id = (select public.fn_mi_empresa_id()))
  with check (empresa_id = (select public.fn_mi_empresa_id()));
-- Sin políticas permisivas: solo lo usan funciones SECURITY DEFINER

-- Envía los avisos ITS pendientes (30 d, 7 d, vencida/desfavorable cada día). Devuelve nº de vehículos avisados.
create or replace function public.fn_its_enviar_avisos()
returns integer
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_hoy   date := (now() at time zone 'Europe/Madrid')::date;
  v_emp   uuid;
  v_n     int;
  v_total int := 0;
  v_txt   text;
  v_crit  int;
begin
  for v_emp in select distinct empresa_id from v_its_estado_vehiculo where estado in ('proxima', 'critica', 'caducada', 'desfavorable')
  loop
    with candidatos as (
      select e.vehiculo_id, e.empresa_id, e.matricula, e.estado, e.dias_restantes,
             case e.estado
               when 'proxima' then 'its:' || e.vehiculo_id || ':' || e.fecha_vencimiento || ':30'
               when 'critica' then 'its:' || e.vehiculo_id || ':' || e.fecha_vencimiento || ':7'
               else 'its:' || e.vehiculo_id || ':' || coalesce(e.its_id::text, '') || ':vencida:' || v_hoy
             end as clave
        from v_its_estado_vehiculo e
       where e.empresa_id = v_emp and e.estado in ('proxima', 'critica', 'caducada', 'desfavorable')
    ), nuevos as (
      insert into vehiculo_its_avisos (empresa_id, vehiculo_id, clave)
      select c.empresa_id, c.vehiculo_id, c.clave from candidatos c
      on conflict (clave) do nothing
      returning clave
    )
    select count(*),
           count(*) filter (where c.estado in ('caducada', 'desfavorable')),
           string_agg(c.matricula || ': ' || case c.estado
                        when 'desfavorable' then 'ITS desfavorable (no asignable)'
                        when 'caducada' then 'ITS vencida hace ' || abs(c.dias_restantes) || ' días (no asignable)'
                        else 'ITS vence en ' || c.dias_restantes || ' días' end,
                      E'\n' order by c.dias_restantes nulls first)
      into v_n, v_crit, v_txt
      from nuevos n join candidatos c on c.clave = n.clave;

    if v_n > 0 then
      perform public.fn_notificar_por_roles(
        array['admin', 'jefe_mantenimiento', 'responsable_farmacia'],
        'alerta',
        '🚑 ITS: ' || v_n || case when v_n = 1 then ' vehículo' else ' vehículos' end
          || case when v_crit > 0 then ' (' || v_crit || ' no asignables)' else '' end,
        left(v_txt, 600),
        'its',
        null,
        jsonb_build_object('vehiculos', v_n, 'no_asignables', v_crit),
        null,
        v_emp);
      v_total := v_total + v_n;
    end if;
  end loop;
  return v_total;
end;
$function$;

revoke all on function public.fn_its_enviar_avisos() from public, anon, authenticated;
grant execute on function public.fn_its_enviar_avisos() to service_role;

-- -------------------------------------------------------------------------------------
-- 7. Alertas de mantenimiento: tipo 'its' (cron diario 05:00)
--    Las alertas 'its' no entran en el aviso genérico a gestores de flota: van por fn_its_enviar_avisos
-- -------------------------------------------------------------------------------------
create or replace function public.fn_refrescar_alertas_mantenimiento(p_notificar boolean default true)
returns jsonb
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_hoy date := (now() at time zone 'Europe/Madrid')::date;
  v_nuevas int;
  v_resueltas int;
  v_avisar int := 0;
  v_total int := 0;
  v_criticas int := 0;
  v_ejemplos text;
  v_emp uuid;
  v_its int := 0;
begin
  if auth.uid() is not null
     and not public.fn_rol_en(array['admin', 'jefe_trafico', 'jefe_mantenimiento', 'responsable_farmacia', 'tecnico']) then
    raise exception 'No tienes permiso para actualizar las alertas de mantenimiento' using errcode = '42501';
  end if;
  perform pg_advisory_xact_lock(hashtext('fn_refrescar_alertas_mantenimiento'));
  drop table if exists _alertas_actuales;
  create temp table _alertas_actuales on commit drop as
  with plazos as (
    select x.tipo || ':' || v.id || ':' || x.fecha as clave, v.empresa_id, x.tipo, v.id as vehiculo_id,
           v.id as entidad_id, x.concepto, x.fecha, (x.fecha - v_hoy) as dias,
           jsonb_build_object('Marca / modelo', trim(coalesce(v.marca, '') || ' ' || coalesce(v.modelo, '')),
                              'Estado vehículo', coalesce(v.estado, '-')) as datos
      from tvehiculos v
      cross join lateral (values
        ('itv', v.proxima_itv, 'ITV'),
        ('seguro', v.fecha_vencimiento_seguro, 'Póliza de seguro'),
        ('homologacion', v.fecha_vencimiento_homologacion, 'Homologación sanitaria'),
        ('mantenimiento_vehiculo', v.proximo_mantenimiento, 'Revisión de mantenimiento')
      ) as x(tipo, fecha, concepto)
     where coalesce(v.estado, '') <> 'baja' and x.fecha is not null
    union all
    select 'mantenimiento_programado:' || m.id || ':' || coalesce(m.fecha_programada, m.fecha), m.empresa_id,
           'mantenimiento_programado', m.vehiculo_id, m.id,
           'Mantenimiento ' || case m.tipo_mantenimiento when 'basico' then 'básico'
                                    else lower(coalesce(m.tipo_mantenimiento, '')) end,
           coalesce(m.fecha_programada, m.fecha), coalesce(m.fecha_programada, m.fecha) - v_hoy,
           jsonb_build_object('Descripción', coalesce(nullif(trim(m.descripcion), ''), '-'),
                              'Taller', coalesce(nullif(trim(m.taller), ''), '-'),
                              'Tipo', coalesce(m.tipo_mantenimiento, '-'))
      from tmantenimientos m
      left join tvehiculos v on v.id = m.vehiculo_id
     where m.estado = 'programado' and coalesce(m.fecha_programada, m.fecha) is not null
       and coalesce(v.estado, '') <> 'baja'
  ),
  ordenes as (
    select o.*, (v_hoy - (o.fecha_entrada at time zone 'Europe/Madrid')::date) as dias,
           case o.estado when 'abierta' then 'Abierta' when 'en_proceso' then 'En proceso'
                         else 'Esperando repuestos' end as estado_txt,
           t.nombre as taller_nombre
      from tordenes_reparacion o
      left join ttalleres t on t.id = o.taller_id
     where o.estado in ('abierta', 'en_proceso', 'esperando_repuestos')
  ),
  esperas as (
    select 'orden_abierta:' || o.id as clave, o.empresa_id, 'orden_abierta' as tipo, o.vehiculo_id, o.id as entidad_id,
           'Orden ' || o.numero_orden || ' lleva ' || o.dias || ' días en taller (' || o.estado_txt || ')' as detalle,
           o.dias,
           jsonb_build_object('Nº orden', o.numero_orden, 'Taller', coalesce(o.taller_nombre, '-'),
                              'Estado orden', o.estado_txt, 'Prioridad', initcap(o.prioridad),
                              'Entrada', to_char(o.fecha_entrada at time zone 'Europe/Madrid', 'DD/MM/YYYY')) as datos
      from ordenes o
    union all
    select 'repuesto_pendiente:' || r.id, o.empresa_id, 'repuesto_pendiente', o.vehiculo_id, r.id,
           '"' || r.descripcion || '" ' || r.estado || ' hace '
             || (v_hoy - (coalesce(r.fecha_pedido, r.created_at) at time zone 'Europe/Madrid')::date) || ' días',
           (v_hoy - (coalesce(r.fecha_pedido, r.created_at) at time zone 'Europe/Madrid')::date),
           jsonb_build_object('Repuesto', r.descripcion, 'Referencia', coalesce(r.referencia, '-'),
                              'Proveedor', coalesce(p.nombre, '-'), 'Estado repuesto', initcap(r.estado),
                              'Pedido', coalesce(to_char(r.fecha_pedido at time zone 'Europe/Madrid', 'DD/MM/YYYY'), '-'),
                              'Nº orden', o.numero_orden)
      from trepuestos_orden r
      join ordenes o on o.id = r.orden_id
      left join tproveedores_taller p on p.id = r.proveedor_id
     where r.estado in ('solicitado', 'pedido')
  )
  select clave, empresa_id, tipo, vehiculo_id, entidad_id,
         concepto || case when dias < 0 then ' vencida' else ' próxima a vencer' end as detalle,
         true as es_plazo, dias, fecha as fecha_limite, datos,
         case when dias < 0 then 'critica' when dias <= 7 then 'aviso' else 'info' end as severidad
    from plazos where dias <= 30
  union all
  select clave, empresa_id, tipo, vehiculo_id, entidad_id, detalle, false, dias, null::date, datos,
         case when dias > 21 then 'critica' else 'aviso' end
    from esperas where dias > 7;

  -- ITS
  insert into _alertas_actuales (clave, empresa_id, tipo, vehiculo_id, entidad_id, detalle, es_plazo, dias,
                                 fecha_limite, datos, severidad)
  select 'its:' || e.vehiculo_id || ':' || coalesce(e.its_id::text, 'sin'),
         e.empresa_id, 'its', e.vehiculo_id, coalesce(e.its_id, e.vehiculo_id),
         case e.estado
           when 'sin_its' then 'Sin ITS registrada'
           when 'desfavorable' then 'ITS desfavorable: vehículo no asignable'
           when 'caducada' then 'ITS vencida: vehículo no asignable'
           else 'ITS próxima a vencer' end,
         e.estado <> 'sin_its',
         coalesce(e.dias_restantes, 0),
         e.fecha_vencimiento,
         jsonb_build_object('Marca / modelo', trim(coalesce(e.marca, '') || ' ' || coalesce(e.modelo, '')),
                            'Entidad', coalesce(e.entidad_certificadora, '-'),
                            'Nº certificado', coalesce(e.numero_certificado, '-'),
                            'Última inspección', coalesce(to_char(e.fecha_inspeccion, 'DD/MM/YYYY'), '-')),
         case when e.estado in ('caducada', 'desfavorable') then 'critica'
              when e.estado = 'critica' then 'aviso'
              else 'info' end
    from v_its_estado_vehiculo e
   where e.estado in ('sin_its', 'proxima', 'critica', 'caducada', 'desfavorable');

  insert into talertas_mantenimiento (clave, empresa_id, tipo, severidad, vehiculo_id, entidad_id, detalle,
                                      es_plazo, dias, fecha_limite, datos)
  select a.clave, a.empresa_id, a.tipo, a.severidad, a.vehiculo_id, a.entidad_id, a.detalle,
         a.es_plazo, a.dias, a.fecha_limite, a.datos
    from _alertas_actuales a
   where not exists (select 1 from talertas_mantenimiento t where t.clave = a.clave);
  get diagnostics v_nuevas = row_count;
  update talertas_mantenimiento t
     set severidad = a.severidad,
         detalle = a.detalle,
         dias = a.dias,
         datos = a.datos,
         empresa_id = a.empresa_id,
         ultima_deteccion = now(),
         estado = case
           when t.estado = 'resuelta' then 'activa'
           when t.estado = 'pospuesta' and t.pospuesta_hasta <= v_hoy then 'activa'
           when t.estado in ('vista', 'pospuesta')
                and public.fn_rango_severidad(a.severidad) > public.fn_rango_severidad(t.severidad) then 'activa'
           else t.estado
         end,
         pospuesta_hasta = case
           when t.estado = 'pospuesta' and (t.pospuesta_hasta <= v_hoy
                or public.fn_rango_severidad(a.severidad) > public.fn_rango_severidad(t.severidad)) then null
           else t.pospuesta_hasta
         end,
         resuelta_at = case when t.estado = 'resuelta' then null else t.resuelta_at end
    from _alertas_actuales a
   where a.clave = t.clave
     and (t.estado = 'resuelta' or t.severidad is distinct from a.severidad or t.dias is distinct from a.dias
          or t.detalle is distinct from a.detalle or t.datos is distinct from a.datos
          or (t.estado = 'pospuesta' and t.pospuesta_hasta <= v_hoy) or t.ultima_deteccion < now() - interval '1 hour');
  update talertas_mantenimiento t
     set estado = 'resuelta', resuelta_at = now(), pospuesta_hasta = null
   where t.estado <> 'resuelta'
     and not exists (select 1 from _alertas_actuales a where a.clave = t.clave);
  get diagnostics v_resueltas = row_count;
  for v_emp in
    select distinct t.empresa_id from talertas_mantenimiento t
     where t.estado = 'activa' and t.severidad in ('aviso', 'critica') and t.tipo <> 'its'
       and public.fn_rango_severidad(t.severidad) > coalesce(public.fn_rango_severidad(t.notificada_severidad), 0)
  loop
    with marcar as (
      update talertas_mantenimiento t
         set notificada_severidad = t.severidad
       where t.estado = 'activa'
         and t.empresa_id = v_emp
         and t.tipo <> 'its'
         and t.severidad in ('aviso', 'critica')
         and public.fn_rango_severidad(t.severidad) > coalesce(public.fn_rango_severidad(t.notificada_severidad), 0)
      returning t.severidad, t.detalle, t.vehiculo_id
    )
    select count(*), count(*) filter (where m.severidad = 'critica'),
           string_agg(coalesce(v.matricula || ': ', '') || m.detalle, E'\n' order by m.severidad = 'critica' desc)
      into v_avisar, v_criticas, v_ejemplos
      from marcar m left join tvehiculos v on v.id = m.vehiculo_id;
    v_total := v_total + v_avisar;
    if p_notificar and v_avisar > 0 then
      perform public.crear_notificacion_gestores_flota(
        'alerta',
        '🔧 ' || v_avisar || case when v_avisar = 1 then ' alerta' else ' alertas' end || ' de mantenimiento'
          || case when v_criticas > 0 then ' (' || v_criticas || ' críticas)' else '' end,
        left(v_ejemplos, 600),
        'alertas_mantenimiento',
        null,
        jsonb_build_object('nuevas_o_empeoradas', v_avisar, 'criticas', v_criticas),
        null,
        v_emp
      );
    end if;
  end loop;

  if p_notificar then
    v_its := public.fn_its_enviar_avisos();
  end if;

  return jsonb_build_object('nuevas', v_nuevas, 'resueltas', v_resueltas, 'avisadas', v_total,
                            'its_avisados', v_its, 'notificado', p_notificar and (v_total + v_its) > 0);
end;
$function$;

-- -------------------------------------------------------------------------------------
-- 8. Storage: certificados ITS en el bucket privado 'documentos'
--    Ruta: its/{empresa_id}/{vehiculo_id}/{fichero}
-- -------------------------------------------------------------------------------------
create policy its_documentos_select on storage.objects for select to authenticated
  using (bucket_id = 'documentos' and (storage.foldername(name))[1] = 'its'
         and (storage.foldername(name))[2] = (select public.fn_mi_empresa_id())::text);
create policy its_documentos_insert on storage.objects for insert to authenticated
  with check (bucket_id = 'documentos' and (storage.foldername(name))[1] = 'its'
              and (storage.foldername(name))[2] = (select public.fn_mi_empresa_id())::text
              and public.fn_rol_en(array['admin', 'jefe_mantenimiento', 'responsable_farmacia']));
create policy its_documentos_update on storage.objects for update to authenticated
  using (bucket_id = 'documentos' and (storage.foldername(name))[1] = 'its'
         and (storage.foldername(name))[2] = (select public.fn_mi_empresa_id())::text
         and public.fn_rol_en(array['admin', 'jefe_mantenimiento', 'responsable_farmacia']));
create policy its_documentos_delete on storage.objects for delete to authenticated
  using (bucket_id = 'documentos' and (storage.foldername(name))[1] = 'its'
         and (storage.foldername(name))[2] = (select public.fn_mi_empresa_id())::text
         and public.fn_rol_en(array['admin', 'jefe_mantenimiento', 'responsable_farmacia']));
