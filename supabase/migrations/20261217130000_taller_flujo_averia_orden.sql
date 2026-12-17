-- =====================================================================
-- Taller: flujo avería <-> orden de reparación, asignación y avisos
-- Plan: docs/plans/taller_jefe_mantenimiento_y_mecanico.md (Fase 1)
--
-- Reglas (en triggers: valen igual para web, móvil y kanban):
--  * Orden: transiciones válidas; cerrar, anular y reabrir solo jefe.
--  * Crear orden con avería -> avería "En reparación" + asignación.
--  * Orden finalizada -> aviso al jefe para confirmar la avería.
--  * El jefe resuelve la avería -> sus órdenes finalizadas se cierran solas.
--  * Resolver/cerrar avería: solo jefaturas (no el mecánico ni el conductor).
--  * Asignar mecánico (orden o avería) -> aviso al mecánico.
--  * Avería crítica -> aviso también a jefe_trafico (sin bloquear vehículo).
--  * Conductor avisado en enRevision / enReparacion / resuelta / cerrada.
--  * Recordatorio horario de averías críticas/altas sin atender.
-- =====================================================================

alter table public.incidencias_vehiculos add column if not exists recordatorio_at timestamptz;

-- ---------------------------------------------------------------------
-- Utilidades
-- ---------------------------------------------------------------------
create or replace function public.fn_taller_es_jefe()
returns boolean
language sql
stable
security definer
set search_path to 'public'
as $$
  select auth.uid() is null or coalesce(public.fn_rol_en(array['admin', 'jefe_mantenimiento']), false)
$$;

create or replace function public.fn_taller_nombre_usuario(p_usuario uuid)
returns text
language sql
stable
security definer
set search_path to 'public'
as $$
  select upper(nullif(trim(coalesce(u.nombre, '') || ' ' || coalesce(u.apellidos, '')), ''))
    from public.usuarios u where u.id = p_usuario
$$;

create or replace function public.fn_taller_matricula(p_vehiculo uuid)
returns text
language sql
stable
security definer
set search_path to 'public'
as $$
  select coalesce((select matricula from public.tvehiculos where id = p_vehiculo), 'Vehículo')
$$;

-- Mecánicos (y jefes de mantenimiento) activos de mi empresa, para asignar
create or replace function public.fn_taller_mecanicos()
returns table (id uuid, nombre text, rol text)
language sql
stable
security definer
set search_path to 'public'
as $$
  select u.id,
         coalesce(public.fn_taller_nombre_usuario(u.id), upper(u.email)),
         case when public.fn_usuario_tiene_rol(u.id, array['mecanico']) then 'mecanico' else 'jefe_mantenimiento' end
    from public.usuarios u
   where u.activo = true
     and u.empresa_id = public.fn_mi_empresa_id()
     and public.fn_usuario_tiene_rol(u.id, array['mecanico', 'jefe_mantenimiento'])
     and public.fn_rol_en(array['admin', 'jefe_mantenimiento', 'jefe_trafico', 'mecanico'])
   order by 3 desc, 2
$$;

-- ---------------------------------------------------------------------
-- Orden: ciclo de estados (BEFORE)
-- ---------------------------------------------------------------------
create or replace function public.fn_tordenes_ciclo_estado()
returns trigger
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_ok boolean;
  v_solo_jefe boolean;
begin
  -- Nombre del mecánico siempre coherente con el asignado
  if new.mecanico_asignado is distinct from (case when tg_op = 'UPDATE' then old.mecanico_asignado end)
     or (tg_op = 'INSERT' and new.mecanico_asignado is not null) then
    new.mecanico_nombre := public.fn_taller_nombre_usuario(new.mecanico_asignado);
  end if;

  if tg_op = 'UPDATE' and new.estado is distinct from old.estado then
    v_ok := case old.estado
      when 'abierta' then new.estado in ('en_proceso', 'esperando_repuestos', 'finalizada', 'anulada')
      when 'en_proceso' then new.estado in ('esperando_repuestos', 'finalizada', 'anulada')
      when 'esperando_repuestos' then new.estado in ('en_proceso', 'finalizada', 'anulada')
      when 'finalizada' then new.estado in ('cerrada', 'en_proceso')
      when 'anulada' then new.estado = 'abierta'
      else false
    end;
    if not v_ok then
      raise exception 'No se puede pasar la orden de "%" a "%"', old.estado, new.estado using errcode = '22023';
    end if;

    v_solo_jefe := new.estado in ('cerrada', 'anulada') or old.estado in ('finalizada', 'anulada');
    if v_solo_jefe and not public.fn_taller_es_jefe()
       and coalesce(current_setting('ambutrack.taller_auto', true), '') <> '1' then
      raise exception 'Solo el jefe de mantenimiento puede cerrar, anular o reabrir una orden' using errcode = '42501';
    end if;

    case new.estado
      when 'en_proceso' then
        new.fecha_inicio_trabajo := coalesce(new.fecha_inicio_trabajo, now());
        if old.estado = 'finalizada' then
          new.fecha_finalizacion := null;
        end if;
      when 'esperando_repuestos' then
        new.fecha_espera_repuestos := now();
      when 'finalizada' then
        new.fecha_finalizacion := coalesce(new.fecha_finalizacion, now());
      when 'cerrada' then
        new.fecha_cierre := coalesce(new.fecha_cierre, now());
      else
        null;
    end case;
  end if;

  return new;
end;
$$;

drop trigger if exists trg_tordenes_ciclo_estado on public.tordenes_reparacion;
create trigger trg_tordenes_ciclo_estado
  before insert or update on public.tordenes_reparacion
  for each row execute function public.fn_tordenes_ciclo_estado();

-- ---------------------------------------------------------------------
-- Orden: efectos y avisos (AFTER)
-- ---------------------------------------------------------------------
create or replace function public.fn_tordenes_avisos()
returns trigger
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_mat text := public.fn_taller_matricula(new.vehiculo_id);
  v_inc record;
  v_meta jsonb;
begin
  v_meta := jsonb_build_object('orden_id', new.id, 'numero_orden', new.numero_orden, 'vehiculo_id', new.vehiculo_id,
                               'matricula', v_mat, 'estado', new.estado, 'incidencia_id', new.incidencia_id);

  -- Orden creada (o enlazada) desde una avería: la avería pasa a "En reparación"
  if new.incidencia_id is not null
     and (tg_op = 'INSERT' or old.incidencia_id is distinct from new.incidencia_id)
     and new.estado not in ('anulada') then
    update public.incidencias_vehiculos i
       set estado = case when i.estado in ('reportada', 'enRevision') then 'enReparacion' else i.estado end,
           taller_id = coalesce(i.taller_id, new.taller_id),
           asignado_a = coalesce(i.asignado_a, new.mecanico_asignado)
     where i.id = new.incidencia_id;
  end if;

  -- Mecánico asignado
  if new.mecanico_asignado is not null
     and (tg_op = 'INSERT' or old.mecanico_asignado is distinct from new.mecanico_asignado)
     and new.mecanico_asignado is distinct from auth.uid() then
    insert into public.tnotificaciones (empresa_id, usuario_destino_id, tipo, titulo, mensaje, entidad_tipo, entidad_id,
                                        metadata, leida, created_at)
    values (new.empresa_id, new.mecanico_asignado, 'orden_reparacion_asignada',
            '🔧 Orden asignada - ' || v_mat,
            'Se te ha asignado la orden ' || coalesce(new.numero_orden, '') || ' (' || v_mat || ').'
              || coalesce(E'\n\n📝 ' || nullif(trim(new.diagnostico), ''), ''),
            'orden_reparacion', new.id::text, v_meta, false, now());
  end if;

  if tg_op = 'UPDATE' and new.estado is distinct from old.estado then
    if new.estado = 'finalizada' then
      select id, titulo, estado into v_inc from public.incidencias_vehiculos where id = new.incidencia_id;
      perform public.fn_notificar_por_roles(
        array['admin', 'jefe_mantenimiento'], 'orden_reparacion_finalizada',
        '✅ Orden finalizada - ' || v_mat,
        'La orden ' || coalesce(new.numero_orden, '') || ' de ' || v_mat || ' está finalizada'
          || coalesce(' por ' || new.mecanico_nombre, '') || '.'
          || case when v_inc.id is not null and v_inc.estado not in ('resuelta', 'cerrada')
                  then E'\n\nConfirma la resolución de la avería "' || v_inc.titulo || '".' else '' end,
        'orden_reparacion', new.id::text, v_meta, auth.uid(), new.empresa_id);
    elsif new.estado = 'esperando_repuestos' then
      perform public.fn_notificar_por_roles(
        array['admin', 'jefe_mantenimiento'], 'orden_reparacion_esperando_repuestos',
        '📦 Orden esperando repuestos - ' || v_mat,
        'La orden ' || coalesce(new.numero_orden, '') || ' de ' || v_mat || ' está parada a la espera de repuestos.',
        'orden_reparacion', new.id::text, v_meta, auth.uid(), new.empresa_id);
    elsif old.estado = 'finalizada' and new.estado = 'en_proceso' and new.mecanico_asignado is not null
          and new.mecanico_asignado is distinct from auth.uid() then
      insert into public.tnotificaciones (empresa_id, usuario_destino_id, tipo, titulo, mensaje, entidad_tipo,
                                          entidad_id, metadata, leida, created_at)
      values (new.empresa_id, new.mecanico_asignado, 'orden_reparacion_reabierta',
              '↩️ Orden reabierta - ' || v_mat,
              'El jefe de mantenimiento ha reabierto la orden ' || coalesce(new.numero_orden, '') || '.',
              'orden_reparacion', new.id::text, v_meta, false, now());
    end if;
  end if;

  return null;
exception when others then
  if sqlstate in ('22023', '42501') then
    raise;
  end if;
  raise warning 'fn_tordenes_avisos: %', sqlerrm;
  return null;
end;
$$;

drop trigger if exists trg_tordenes_avisos on public.tordenes_reparacion;
create trigger trg_tordenes_avisos
  after insert or update on public.tordenes_reparacion
  for each row execute function public.fn_tordenes_avisos();

-- ---------------------------------------------------------------------
-- Avería: reglas de estado y asignación (BEFORE)
-- ---------------------------------------------------------------------
create or replace function public.fn_incidencias_ciclo_estado()
returns trigger
language plpgsql
security definer
set search_path to 'public'
as $$
begin
  if new.asignado_a is distinct from (case when tg_op = 'UPDATE' then old.asignado_a end) then
    new.fecha_asignacion := case when new.asignado_a is null then null else now() end;
  end if;

  if tg_op = 'UPDATE' and new.estado is distinct from old.estado then
    if new.estado in ('resuelta', 'cerrada')
       and auth.uid() is not null
       and not coalesce(public.fn_rol_en(array['admin', 'jefe_mantenimiento', 'jefe_trafico', 'coordinador']), false) then
      raise exception 'Solo el jefe de mantenimiento puede dar la avería por resuelta' using errcode = '42501';
    end if;
    if new.estado = 'resuelta' then
      new.fecha_resolucion := coalesce(new.fecha_resolucion, now());
    elsif new.estado not in ('resuelta', 'cerrada') then
      new.fecha_resolucion := null;
    end if;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_incidencias_ciclo_estado on public.incidencias_vehiculos;
create trigger trg_incidencias_ciclo_estado
  before insert or update on public.incidencias_vehiculos
  for each row execute function public.fn_incidencias_ciclo_estado();

-- ---------------------------------------------------------------------
-- Avería: efectos (AFTER) -> asignación y cierre de órdenes finalizadas
-- ---------------------------------------------------------------------
create or replace function public.fn_incidencias_efectos()
returns trigger
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_mat text := public.fn_taller_matricula(new.vehiculo_id);
begin
  if new.asignado_a is not null
     and (tg_op = 'INSERT' or old.asignado_a is distinct from new.asignado_a)
     and new.asignado_a is distinct from auth.uid() then
    insert into public.tnotificaciones (empresa_id, usuario_destino_id, tipo, titulo, mensaje, entidad_tipo, entidad_id,
                                        metadata, leida, created_at)
    values (new.empresa_id, new.asignado_a, 'incidencia_vehiculo_asignada',
            '🛠️ Avería asignada - ' || v_mat,
            'Se te ha asignado la avería "' || new.titulo || '" (' || v_mat || ').',
            'incidencia_vehiculo', new.id::text,
            jsonb_build_object('vehiculo_id', new.vehiculo_id, 'matricula', v_mat, 'prioridad', new.prioridad,
                               'titulo', new.titulo, 'estado', new.estado),
            false, now());
  end if;

  -- El jefe confirma la avería: sus órdenes finalizadas se cierran
  if tg_op = 'UPDATE' and new.estado is distinct from old.estado and new.estado in ('resuelta', 'cerrada') then
    perform set_config('ambutrack.taller_auto', '1', true);
    update public.tordenes_reparacion set estado = 'cerrada'
     where incidencia_id = new.id and estado = 'finalizada';
    perform set_config('ambutrack.taller_auto', '', true);
  end if;
  return null;
end;
$$;

drop trigger if exists trg_incidencias_efectos on public.incidencias_vehiculos;
create trigger trg_incidencias_efectos
  after insert or update on public.incidencias_vehiculos
  for each row execute function public.fn_incidencias_efectos();

-- ---------------------------------------------------------------------
-- Avisos al conductor: enRevision / enReparacion / resuelta / cerrada
-- ---------------------------------------------------------------------
create or replace function public.fn_notificar_cambio_estado_averia()
returns trigger
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_matricula text;
  v_titulo text;
  v_mensaje text;
begin
  if new.reportado_por is null
     or new.reportado_por = auth.uid()
     or not exists (select 1 from usuarios u where u.id = new.reportado_por and u.activo) then
    return new;
  end if;

  v_matricula := public.fn_taller_matricula(new.vehiculo_id);

  case new.estado
    when 'enRevision' then
      v_titulo := '👀 Incidencia en revisión - ' || v_matricula;
      v_mensaje := 'Mantenimiento ha recibido tu incidencia "' || new.titulo || '" y la está revisando.';
    when 'enReparacion' then
      v_titulo := '🔧 Incidencia en reparación - ' || v_matricula;
      v_mensaje := 'Tu incidencia "' || new.titulo || '" está en reparación.';
    when 'resuelta' then
      v_titulo := '✅ Incidencia resuelta - ' || v_matricula;
      v_mensaje := 'Tu incidencia "' || new.titulo || '" se ha resuelto.'
        || coalesce(E'\n\n🛠️ Solución: ' || nullif(trim(new.solucion_aplicada), ''), '');
    else
      v_titulo := '📁 Incidencia cerrada - ' || v_matricula;
      v_mensaje := 'Tu incidencia "' || new.titulo || '" se ha cerrado.';
  end case;
  v_mensaje := v_mensaje || E'\n\n🚗 Vehículo: ' || v_matricula;

  insert into tnotificaciones (
    usuario_destino_id, tipo, titulo, mensaje, entidad_tipo, entidad_id, metadata, leida, fecha_lectura, created_at
  ) values (
    new.reportado_por, 'incidencia_vehiculo_actualizada', v_titulo, v_mensaje, 'incidencia_vehiculo', new.id::text,
    jsonb_build_object('vehiculo_id', new.vehiculo_id, 'matricula', v_matricula, 'prioridad', new.prioridad,
                       'titulo', new.titulo, 'estado_anterior', old.estado, 'estado', new.estado,
                       'solucion_aplicada', new.solucion_aplicada),
    false, null, now()
  );
  return new;
exception when others then
  raise warning 'fn_notificar_cambio_estado_averia: no se pudo notificar %: %', new.id, sqlerrm;
  return new;
end;
$$;

drop trigger if exists trg_notificar_cambio_estado_averia on public.incidencias_vehiculos;
create trigger trg_notificar_cambio_estado_averia
  after update of estado on public.incidencias_vehiculos
  for each row
  when (old.estado is distinct from new.estado
        and new.estado = any (array['enRevision', 'enReparacion', 'resuelta', 'cerrada']))
  execute function public.fn_notificar_cambio_estado_averia();

-- ---------------------------------------------------------------------
-- Avería nueva: crítica -> también jefe de tráfico (solo aviso)
-- ---------------------------------------------------------------------
create or replace function public.fn_notificar_nueva_averia()
returns trigger
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  c record;
  v_mat text;
begin
  select * into c from public.fn_aviso_averia_contenido(new);
  perform public.crear_notificacion_gestores_flota(
    'incidencia_vehiculo_reportada', c.titulo, c.mensaje, 'incidencia_vehiculo', new.id::text,
    c.metadata, coalesce(auth.uid(), new.reportado_por), new.empresa_id
  );

  if new.prioridad = 'critica' then
    v_mat := public.fn_taller_matricula(new.vehiculo_id);
    perform public.fn_notificar_por_roles(
      array['jefe_trafico'], 'incidencia_vehiculo_critica',
      '🚨 Vehículo inmovilizado - ' || v_mat,
      'Se ha reportado una avería CRÍTICA en ' || v_mat || ': ' || new.titulo
        || E'.\n\nEl vehículo puede no estar disponible. Mantenimiento ya está avisado.',
      'incidencia_vehiculo', new.id::text, c.metadata, coalesce(auth.uid(), new.reportado_por), new.empresa_id
    );
  end if;
  return new;
exception when others then
  raise warning 'fn_notificar_nueva_averia: no se pudo notificar la avería %: %', new.id, sqlerrm;
  return new;
end;
$$;

-- ---------------------------------------------------------------------
-- Recordatorio de averías sin atender (cron horario)
-- Umbrales en empresas.configuracion.parametros:
--   horas_aviso_averia_critica (4 por defecto), horas_aviso_averia_alta (24)
-- ---------------------------------------------------------------------
create or replace function public.fn_taller_recordar_averias()
returns integer
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  r record;
  v_count integer := 0;
begin
  for r in
    select i.*, public.fn_taller_matricula(i.vehiculo_id) as matricula,
           make_interval(hours => case i.prioridad
             when 'critica' then coalesce((e.configuracion -> 'parametros' ->> 'horas_aviso_averia_critica')::int, 4)
             else coalesce((e.configuracion -> 'parametros' ->> 'horas_aviso_averia_alta')::int, 24) end) as umbral
      from public.incidencias_vehiculos i
      join public.empresas e on e.id = i.empresa_id
     where i.estado = 'reportada'
       and i.prioridad in ('critica', 'alta')
       and i.fecha_reporte > now() - interval '30 days'
  loop
    continue when r.fecha_reporte > now() - r.umbral;
    continue when r.recordatorio_at is not null and r.recordatorio_at > now() - r.umbral;

    perform public.fn_notificar_por_roles(
      array['admin', 'jefe_mantenimiento'], 'incidencia_vehiculo_sin_atender',
      '⏰ Avería sin atender - ' || r.matricula,
      'La avería "' || r.titulo || '" (prioridad ' || case r.prioridad when 'critica' then 'CRÍTICA' else 'alta' end
        || ') lleva ' || floor(extract(epoch from now() - r.fecha_reporte) / 3600)::int
        || ' h sin revisar.',
      'incidencia_vehiculo', r.id::text,
      jsonb_build_object('vehiculo_id', r.vehiculo_id, 'matricula', r.matricula, 'prioridad', r.prioridad,
                         'titulo', r.titulo),
      null, r.empresa_id);

    update public.incidencias_vehiculos set recordatorio_at = now() where id = r.id;
    v_count := v_count + 1;
  end loop;
  return v_count;
end;
$$;

revoke execute on function public.fn_taller_recordar_averias() from public, anon, authenticated;

select cron.unschedule('taller-recordar-averias')
 where exists (select 1 from cron.job where jobname = 'taller-recordar-averias');
select cron.schedule('taller-recordar-averias', '15 * * * *', 'select public.fn_taller_recordar_averias();');

-- ---------------------------------------------------------------------
-- Historial de estados de una orden (desde audit_log)
-- ---------------------------------------------------------------------
create or replace function public.fn_taller_historial_orden(p_orden_id uuid)
returns table (estado text, fecha timestamptz, usuario_nombre text)
language plpgsql
stable
security definer
set search_path to 'public'
as $$
declare
  v_orden record;
begin
  if not coalesce(public.fn_rol_en(array['admin', 'jefe_mantenimiento', 'jefe_trafico', 'mecanico']), false) then
    raise exception 'Permiso denegado' using errcode = '42501';
  end if;
  select o.created_at, o.created_by, o.empresa_id into v_orden
    from public.tordenes_reparacion o where o.id = p_orden_id;
  if not found or v_orden.empresa_id <> public.fn_mi_empresa_id() then
    raise exception 'Orden no encontrada' using errcode = 'P0002';
  end if;

  return query
  select 'abierta'::text, v_orden.created_at, coalesce(public.fn_taller_nombre_usuario(v_orden.created_by), '')
  union all
  select a.datos_despues ->> 'estado', a.created_at,
         upper(coalesce(nullif(trim(coalesce(u.nombre, '') || ' ' || coalesce(u.apellidos, '')), ''),
                        a.usuario_email, ''))
    from public.audit_log a
    left join public.usuarios u on u.id = a.usuario_id
   where a.tabla = 'tordenes_reparacion'
     and a.registro_id = p_orden_id::text
     and a.accion = 'UPDATE'
     and (a.datos_antes ->> 'estado') is distinct from (a.datos_despues ->> 'estado')
  order by 2;
end;
$$;

grant execute on function public.fn_taller_mecanicos() to authenticated;
grant execute on function public.fn_taller_historial_orden(uuid) to authenticated;

-- Historial de averías: el mecánico también puede consultarlo
create or replace function public.fn_jm_historial_incidencia(p_incidencia_id uuid)
returns table (estado text, fecha timestamptz, usuario_nombre text)
language plpgsql
stable
security definer
set search_path to 'public'
as $$
declare
  v_empresa uuid := public.fn_mi_empresa_id();
  v_inc record;
begin
  if v_empresa is null or not coalesce(public.fn_rol_en(array['admin', 'jefe_mantenimiento', 'mecanico']), false) then
    raise exception 'Permiso denegado' using errcode = '42501';
  end if;
  select i.estado, i.fecha_reporte, i.reportado_por_nombre, i.empresa_id
    into v_inc
    from public.incidencias_vehiculos i
   where i.id = p_incidencia_id;
  if not found or v_inc.empresa_id <> v_empresa then
    raise exception 'Incidencia no encontrada' using errcode = 'P0002';
  end if;

  return query
  select 'reportada'::text, v_inc.fecha_reporte, upper(coalesce(v_inc.reportado_por_nombre, ''))
  union all
  select a.datos_despues ->> 'estado', a.created_at,
         upper(coalesce(nullif(trim(coalesce(u.nombre, '') || ' ' || coalesce(u.apellidos, '')), ''), a.usuario_email, ''))
    from public.audit_log a
    left join public.usuarios u on u.id = a.usuario_id
   where a.tabla = 'incidencias_vehiculos'
     and a.registro_id = p_incidencia_id::text
     and a.accion = 'UPDATE'
     and (a.datos_antes ->> 'estado') is distinct from (a.datos_despues ->> 'estado')
  order by 2;
end;
$$;
