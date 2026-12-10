-- =====================================================================================
-- Rol "Responsable de Farmacia y Material" (responsable_farmacia)
-- Plan: docs/plans/rol_responsable_farmacia_its.md
--
-- El almacén sanitario (stock, lotes, FEFO, caducidades, electromedicina, dotación de vehículos y
-- solicitudes de reposición) pasa de jefe_mantenimiento a responsable_farmacia.
-- jefe_mantenimiento conserva la mecánica (vehículos, ITV, taller, órdenes, repuestos y averías).
-- Transición: el jefe de mantenimiento actual recibe responsable_farmacia como rol extra (usuario_roles).
-- =====================================================================================

-- -------------------------------------------------------------------------------------
-- 1. Rol
-- -------------------------------------------------------------------------------------
insert into public.roles (nombre, descripcion, permisos)
select 'responsable_farmacia', 'Responsable de Farmacia y Material',
       jsonb_build_object(
         'read', jsonb_build_array('*'),
         'create', jsonb_build_array('almacen', 'stock', 'productos', 'proveedores', 'electromedicina',
                                     'equipamiento', 'its'),
         'update', jsonb_build_array('almacen', 'stock', 'productos', 'proveedores', 'electromedicina',
                                     'equipamiento', 'its'),
         'delete', jsonb_build_array('almacen', 'productos', 'proveedores'))
 where not exists (select 1 from public.roles where nombre = 'responsable_farmacia');

alter table public.usuarios drop constraint if exists usuarios_rol_check;
alter table public.usuarios add constraint usuarios_rol_check check (rol = any (array[
  'admin', 'administrativo', 'conductor', 'coordinador', 'jefe_mantenimiento', 'jefe_personal', 'jefe_trafico',
  'operador', 'responsable_farmacia', 'sanitario', 'tecnico'
]::text[]));

-- -------------------------------------------------------------------------------------
-- 2. Avisos por roles
-- -------------------------------------------------------------------------------------
create or replace function public.fn_notificar_por_roles(
  p_roles text[], p_tipo text, p_titulo text, p_mensaje text, p_entidad_tipo text default null,
  p_entidad_id text default null, p_metadata jsonb default '{}'::jsonb, p_excluir_usuario_id uuid default null,
  p_empresa_id uuid default null)
returns void
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_usuario record;
  v_empresa uuid := coalesce(p_empresa_id, public.fn_mi_empresa_id());
begin
  if v_empresa is null then
    raise notice 'fn_notificar_por_roles: sin empresa, no se notifica';
    return;
  end if;
  for v_usuario in
    select id from public.usuarios
     where activo = true
       and public.fn_usuario_tiene_rol(id, p_roles)
       and empresa_id = v_empresa
       and (p_excluir_usuario_id is null or id <> p_excluir_usuario_id)
  loop
    if p_tipo = 'incidencia_vehiculo_reportada' and p_entidad_id is not null and exists (
      select 1 from public.tnotificaciones n
       where n.usuario_destino_id = v_usuario.id and n.tipo = p_tipo and n.entidad_id = p_entidad_id
    ) then
      continue;
    end if;
    insert into public.tnotificaciones (
      empresa_id, usuario_destino_id, tipo, titulo, mensaje, entidad_tipo, entidad_id,
      metadata, leida, fecha_lectura, created_at
    ) values (
      v_empresa, v_usuario.id, p_tipo, p_titulo, p_mensaje, p_entidad_tipo, p_entidad_id,
      p_metadata, false, null, now()
    );
  end loop;
end;
$function$;

-- Solo de uso interno (desde otras funciones SECURITY DEFINER)
revoke all on function public.fn_notificar_por_roles(text[], text, text, text, text, text, jsonb, uuid, uuid)
  from public, anon, authenticated;
grant execute on function public.fn_notificar_por_roles(text[], text, text, text, text, text, jsonb, uuid, uuid)
  to service_role;

-- Gestores de flota (mecánica): misma firma, ahora delega
create or replace function public.crear_notificacion_gestores_flota(
  p_tipo text, p_titulo text, p_mensaje text, p_entidad_tipo text default null, p_entidad_id text default null,
  p_metadata jsonb default '{}'::jsonb, p_excluir_usuario_id uuid default null, p_empresa_id uuid default null)
returns void
language plpgsql
security definer
set search_path to 'public'
as $function$
begin
  perform public.fn_notificar_por_roles(array['admin', 'jefe_mantenimiento'], p_tipo, p_titulo, p_mensaje,
    p_entidad_tipo, p_entidad_id, p_metadata, p_excluir_usuario_id, p_empresa_id);
end;
$function$;

-- Farmacia y material (sanitario)
create or replace function public.crear_notificacion_farmacia(
  p_tipo text, p_titulo text, p_mensaje text, p_entidad_tipo text default null, p_entidad_id text default null,
  p_metadata jsonb default '{}'::jsonb, p_excluir_usuario_id uuid default null, p_empresa_id uuid default null)
returns void
language plpgsql
security definer
set search_path to 'public'
as $function$
begin
  perform public.fn_notificar_por_roles(array['admin', 'responsable_farmacia'], p_tipo, p_titulo, p_mensaje,
    p_entidad_tipo, p_entidad_id, p_metadata, p_excluir_usuario_id, p_empresa_id);
end;
$function$;

revoke all on function public.crear_notificacion_farmacia(text, text, text, text, text, jsonb, uuid, uuid)
  from public, anon, authenticated;
grant execute on function public.crear_notificacion_farmacia(text, text, text, text, text, jsonb, uuid, uuid)
  to service_role;

-- -------------------------------------------------------------------------------------
-- 3. Funciones de almacén sanitario → responsable_farmacia
-- -------------------------------------------------------------------------------------
create or replace function public.fn_sv_exigir_almacen()
returns void
language plpgsql
stable security definer
set search_path to 'public'
as $function$
begin
  if coalesce(public.fn_rol_en(array['admin', 'responsable_farmacia', 'tecnico']), false) = false then
    raise exception 'Permiso denegado: solo personal de almacén' using errcode = '42501';
  end if;
end;
$function$;

create or replace function public.fn_stock_vehiculo_proteger_plantilla()
returns trigger
language plpgsql
set search_path to 'public'
as $function$
begin
  if current_user in ('authenticated', 'anon')
     and not public.fn_rol_en(array['admin', 'responsable_farmacia'])
     and (new.excluido          is distinct from old.excluido
       or new.origen            is distinct from old.origen
       or new.plantilla_item_id is distinct from old.plantilla_item_id
       or new.vehiculo_id       is distinct from old.vehiculo_id
       or (old.plantilla_item_id is not null and new.producto_id is distinct from old.producto_id))
  then
    raise exception 'Solo administración o el responsable de farmacia y material pueden modificar la dotación del vehículo';
  end if;
  new.updated_at := now();
  new.updated_by := coalesce(auth.uid(), new.updated_by);
  return new;
end;
$function$;

create or replace function public.rpc_aplicar_plantilla_equipamiento(p_plantilla_id uuid)
returns integer
language plpgsql
security definer
set search_path to 'public'
as $function$
begin
  perform public.fn_exigir_misma_empresa('plantillas_equipamiento', p_plantilla_id);
  if not public.fn_rol_en(array['admin', 'responsable_farmacia']) then
    raise exception 'No tienes permisos para aplicar plantillas de equipamiento';
  end if;
  return fn_aplicar_plantillas_equipamiento(p_plantilla_id, null, null);
end;
$function$;

create or replace function public.fn_registrar_lote_vehiculo(
  p_vehiculo_id uuid, p_producto_id uuid, p_cantidad integer, p_lote text default null,
  p_fecha_caducidad date default null, p_motivo text default null)
returns json
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_sv      uuid;
  v_ant     integer;
  v_nueva   integer;
  v_lote_id uuid;
begin
  perform fn_exigir_misma_empresa('tvehiculos', p_vehiculo_id);
  if coalesce(fn_rol_en(array['admin', 'responsable_farmacia', 'tecnico', 'jefe_trafico', 'conductor', 'sanitario']),
              false) = false then
    raise exception 'Permiso denegado' using errcode = '42501';
  end if;
  if p_cantidad is null or p_cantidad <= 0 then
    raise exception 'Cantidad no válida: %', p_cantidad using errcode = '22023';
  end if;

  v_sv := fn_sv_linea_destino(p_vehiculo_id, p_producto_id);
  select cantidad_actual into v_ant from stock_vehiculo where id = v_sv;

  insert into stock_vehiculo_lotes (stock_vehiculo_id, lote, fecha_caducidad, cantidad, updated_by)
  values (v_sv, nullif(btrim(p_lote), ''), p_fecha_caducidad, p_cantidad, auth.uid())
  on conflict (stock_vehiculo_id, lote, fecha_caducidad)
  do update set cantidad = stock_vehiculo_lotes.cantidad + excluded.cantidad, updated_at = now(),
                updated_by = excluded.updated_by
  returning id into v_lote_id;

  select cantidad_actual into v_nueva from stock_vehiculo where id = v_sv;

  insert into movimientos_stock (
    stock_vehiculo_id, vehiculo_id, producto_id, tipo, cantidad, cantidad_anterior, cantidad_nueva, motivo, lote,
    usuario_id
  ) values (
    v_sv, p_vehiculo_id, p_producto_id, 'entrada', p_cantidad, v_ant, v_nueva,
    coalesce(nullif(btrim(p_motivo), ''), 'Alta manual en vehículo'), nullif(btrim(p_lote), ''), auth.uid()
  );

  return json_build_object('success', true, 'stock_vehiculo_id', v_sv, 'lote_vehiculo_id', v_lote_id,
                           'cantidad_anterior', v_ant, 'cantidad_nueva', v_nueva);
end;
$function$;

create or replace function public.fn_editar_lote_vehiculo(
  p_lote_id uuid, p_lote text, p_fecha_caducidad date, p_cantidad integer)
returns json
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_lote stock_vehiculo_lotes%rowtype;
  v_sv   stock_vehiculo%rowtype;
  v_nueva integer;
begin
  perform fn_exigir_misma_empresa('stock_vehiculo_lotes', p_lote_id);
  if coalesce(fn_rol_en(array['admin', 'responsable_farmacia', 'tecnico', 'jefe_trafico', 'conductor', 'sanitario']),
              false) = false then
    raise exception 'Permiso denegado' using errcode = '42501';
  end if;
  if p_cantidad is null or p_cantidad < 0 then
    raise exception 'Cantidad no válida: %', p_cantidad using errcode = '22023';
  end if;

  select * into v_lote from stock_vehiculo_lotes where id = p_lote_id for update;
  if not found then
    raise exception 'Lote del vehículo no encontrado' using errcode = 'P0002';
  end if;
  select * into v_sv from stock_vehiculo where id = v_lote.stock_vehiculo_id for update;

  begin
    update stock_vehiculo_lotes
       set lote = nullif(btrim(p_lote), ''), fecha_caducidad = p_fecha_caducidad, cantidad = p_cantidad,
           updated_at = now(), updated_by = auth.uid()
     where id = p_lote_id;
  exception when unique_violation then
    raise exception 'Ya existe ese lote con esa caducidad en la línea' using errcode = '23505';
  end;

  select cantidad_actual into v_nueva from stock_vehiculo where id = v_sv.id;
  if v_nueva <> v_sv.cantidad_actual then
    insert into movimientos_stock (
      stock_vehiculo_id, vehiculo_id, producto_id, tipo, cantidad, cantidad_anterior, cantidad_nueva, motivo, lote,
      usuario_id
    ) values (
      v_sv.id, v_sv.vehiculo_id, v_sv.producto_id, 'ajuste', abs(v_nueva - v_sv.cantidad_actual),
      v_sv.cantidad_actual, v_nueva, 'Corrección de lote', nullif(btrim(p_lote), ''), auth.uid()
    );
  end if;
  return json_build_object('success', true, 'cantidad_anterior', v_sv.cantidad_actual, 'cantidad_nueva', v_nueva);
end;
$function$;

-- Solicitud de reposición: el aviso va a farmacia, no a los gestores de flota
create or replace function public.fn_solicitar_reposicion(
  p_vehiculo_id uuid, p_producto_id uuid, p_cantidad integer, p_causa text default 'falta'::text,
  p_observaciones text default null, p_lote_vehiculo_id uuid default null)
returns uuid
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_id uuid;
  v_sv uuid;
begin
  perform fn_exigir_misma_empresa('tvehiculos', p_vehiculo_id);
  perform fn_exigir_misma_empresa('stock_vehiculo_lotes', p_lote_vehiculo_id);
  if auth.uid() is null or fn_rol_actual() is null then
    raise exception 'Permiso denegado' using errcode = '42501';
  end if;
  if p_cantidad is null or p_cantidad <= 0 then
    raise exception 'Cantidad no válida: %', p_cantidad using errcode = '22023';
  end if;

  if p_lote_vehiculo_id is not null then
    select l.stock_vehiculo_id into v_sv
      from stock_vehiculo_lotes l
      join stock_vehiculo sv on sv.id = l.stock_vehiculo_id
     where l.id = p_lote_vehiculo_id and sv.vehiculo_id = p_vehiculo_id and sv.producto_id = p_producto_id;
    if v_sv is null then
      raise exception 'El lote no corresponde a ese vehículo y producto' using errcode = '22023';
    end if;
  else
    select id into v_sv from stock_vehiculo
     where vehiculo_id = p_vehiculo_id and producto_id = p_producto_id
     order by excluido, (plantilla_item_id is null), id
     limit 1;
  end if;

  begin
    insert into solicitudes_reposicion (vehiculo_id, producto_id, stock_vehiculo_id, lote_vehiculo_id, cantidad, causa,
                                        observaciones)
    values (p_vehiculo_id, p_producto_id, v_sv, p_lote_vehiculo_id, p_cantidad, coalesce(p_causa, 'falta'),
            nullif(btrim(p_observaciones), ''))
    returning id into v_id;
  exception when unique_violation then
    raise exception 'Ya hay una solicitud pendiente de este material para el vehículo' using errcode = '23505';
  end;

  perform crear_notificacion_farmacia(
    'reposicion_solicitada',
    'Solicitud de reposición',
    fn_sr_descripcion(v_id),
    'solicitud_reposicion',
    v_id::text,
    jsonb_build_object('vehiculo_id', p_vehiculo_id, 'producto_id', p_producto_id, 'causa', p_causa),
    auth.uid()
  );
  return v_id;
end;
$function$;

-- -------------------------------------------------------------------------------------
-- 4. Funciones compartidas: se añade responsable_farmacia
-- -------------------------------------------------------------------------------------
create or replace function public.fn_puede_ver_personal()
returns boolean
language sql
stable security definer
set search_path to 'public'
as $function$
  select coalesce(public.fn_rol_en(array[
    'admin', 'jefe_personal', 'jefe_trafico', 'coordinador',
    'administrativo', 'operador', 'jefe_mantenimiento', 'responsable_farmacia']), false)
$function$;

create or replace function public.fn_historial_registro(p_tabla text, p_registro_id text, p_limit integer default 100)
returns setof audit_log
language plpgsql
stable security definer
set search_path to 'public'
as $function$
declare
  v_roles text[];
begin
  v_roles := case p_tabla
    when 'tvehiculos'            then array['admin','jefe_trafico','jefe_mantenimiento','responsable_farmacia','tecnico','coordinador','administrativo']
    when 'tmantenimientos'       then array['admin','jefe_trafico','jefe_mantenimiento','tecnico']
    when 'titv_revisiones'       then array['admin','jefe_trafico','jefe_mantenimiento','tecnico']
    when 'vehiculo_its'          then array['admin','jefe_trafico','jefe_mantenimiento','responsable_farmacia']
    when 'tordenes_reparacion'   then array['admin','jefe_trafico','jefe_mantenimiento','tecnico']
    when 'ttalleres'             then array['admin','jefe_trafico','jefe_mantenimiento','tecnico']
    when 'incidencias_vehiculos' then array['admin','jefe_trafico','jefe_mantenimiento','tecnico','coordinador']
    when 'traslados'             then array['admin','jefe_trafico','coordinador','administrativo']
    when 'servicios'             then array['admin','jefe_trafico','coordinador','administrativo']
    when 'servicios_recurrentes' then array['admin','jefe_trafico','coordinador','administrativo']
    when 'pacientes'             then array['admin','jefe_trafico','coordinador','administrativo']
    when 'incidencias'           then array['admin','jefe_personal','jefe_trafico','coordinador','administrativo']
    when 'turnos'                then array['admin','jefe_personal','jefe_trafico','coordinador']
    when 'tpersonal'             then array['admin','jefe_personal']
    when 'historial_medico'      then array['admin','jefe_personal']
    when 'ausencias'             then array['admin','jefe_personal']
    when 'vacaciones'            then array['admin','jefe_personal']
    when 'contratos'             then array['admin','jefe_personal','jefe_trafico','administrativo']
    when 'stock'                 then array['admin','responsable_farmacia','tecnico']
    when 'productos'             then array['admin','responsable_farmacia','tecnico']
    when 'proveedores'           then array['admin','responsable_farmacia','tecnico']
    else array['admin']
  end;

  if not public.fn_rol_en(v_roles) then
    return;
  end if;

  return query
    select a.*
      from public.audit_log a
     where a.tabla = p_tabla
       and a.registro_id = p_registro_id
       and a.empresa_id = public.fn_mi_empresa_id()
     order by a.created_at desc
     limit least(greatest(p_limit, 1), 500);
end $function$;

-- fn_gestionar_alerta_mantenimiento: farmacia solo puede gestionar las alertas de tipo 'its'
create or replace function public.fn_gestionar_alerta_mantenimiento(
  p_id uuid, p_accion text, p_hasta date default null, p_nota text default null)
returns void
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_alerta talertas_mantenimiento%rowtype;
  v_hoy date := (now() at time zone 'Europe/Madrid')::date;
begin
  perform public.fn_exigir_misma_empresa('talertas_mantenimiento', p_id);

  select * into v_alerta from talertas_mantenimiento where id = p_id for update;
  if not found then
    raise exception 'La alerta no existe' using errcode = 'P0002';
  end if;

  if not public.fn_rol_en(array['admin', 'jefe_trafico', 'jefe_mantenimiento', 'tecnico'])
     and not (v_alerta.tipo = 'its' and public.fn_rol_en(array['responsable_farmacia'])) then
    raise exception 'No tienes permiso para gestionar alertas de mantenimiento' using errcode = '42501';
  end if;

  if p_accion = 'nota' then
    update talertas_mantenimiento
       set nota = nullif(trim(p_nota), ''), gestionada_por = auth.uid(), gestionada_at = now()
     where id = p_id;
    return;
  end if;

  if v_alerta.estado = 'resuelta' then
    raise exception 'La alerta ya está resuelta' using errcode = '22023';
  end if;

  if p_accion = 'vista' then
    update talertas_mantenimiento
       set estado = 'vista', pospuesta_hasta = null, gestionada_por = auth.uid(), gestionada_at = now()
     where id = p_id;
  elsif p_accion = 'posponer' then
    if p_hasta is null or p_hasta <= v_hoy then
      raise exception 'La fecha de posposición debe ser posterior a hoy' using errcode = '22023';
    end if;
    update talertas_mantenimiento
       set estado = 'pospuesta', pospuesta_hasta = p_hasta, gestionada_por = auth.uid(), gestionada_at = now()
     where id = p_id;
  elsif p_accion = 'reactivar' then
    update talertas_mantenimiento
       set estado = 'activa', pospuesta_hasta = null, gestionada_por = auth.uid(), gestionada_at = now()
     where id = p_id;
  else
    raise exception 'Acción no válida: %', p_accion using errcode = '22023';
  end if;

  if p_nota is not null then
    update talertas_mantenimiento set nota = nullif(trim(p_nota), '') where id = p_id;
  end if;
end;
$function$;

-- -------------------------------------------------------------------------------------
-- 5. RLS
--    Almacén sanitario: jefe_mantenimiento → responsable_farmacia
--    (fn_rol_actual() pasa a fn_rol_en() para respetar el multirol)
-- -------------------------------------------------------------------------------------
alter policy alertas_stock_delete on public.alertas_stock
  using (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text]));
alter policy alertas_stock_insert on public.alertas_stock
  with check (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text, 'tecnico'::text, 'jefe_trafico'::text, 'conductor'::text, 'sanitario'::text]));
alter policy alertas_stock_update on public.alertas_stock
  using (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text, 'tecnico'::text, 'jefe_trafico'::text, 'conductor'::text, 'sanitario'::text]))
  with check (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text, 'tecnico'::text, 'jefe_trafico'::text, 'conductor'::text, 'sanitario'::text]));
alter policy almacenes_delete on public.almacenes
  using (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text]));
alter policy almacenes_insert on public.almacenes
  with check (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text, 'tecnico'::text]));
alter policy almacenes_select on public.almacenes
  using (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text, 'tecnico'::text, 'jefe_trafico'::text]));
alter policy almacenes_update on public.almacenes
  using (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text, 'tecnico'::text]))
  with check (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text, 'tecnico'::text]));
alter policy detalle_entradas_almacen_delete on public.detalle_entradas_almacen
  using (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text]));
alter policy detalle_entradas_almacen_insert on public.detalle_entradas_almacen
  with check (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text, 'tecnico'::text]));
alter policy detalle_entradas_almacen_select on public.detalle_entradas_almacen
  using (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text, 'tecnico'::text, 'jefe_trafico'::text]));
alter policy detalle_entradas_almacen_update on public.detalle_entradas_almacen
  using (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text, 'tecnico'::text]))
  with check (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text, 'tecnico'::text]));
alter policy entradas_almacen_delete on public.entradas_almacen
  using (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text]));
alter policy entradas_almacen_insert on public.entradas_almacen
  with check (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text, 'tecnico'::text]));
alter policy entradas_almacen_select on public.entradas_almacen
  using (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text, 'tecnico'::text, 'jefe_trafico'::text]));
alter policy entradas_almacen_update on public.entradas_almacen
  using (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text, 'tecnico'::text]))
  with check (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text, 'tecnico'::text]));
alter policy mantenimiento_electromedicina_delete on public.mantenimiento_electromedicina
  using (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text]));
alter policy mantenimiento_electromedicina_insert on public.mantenimiento_electromedicina
  with check (fn_rol_en(ARRAY['admin'::text, 'jefe_trafico'::text, 'responsable_farmacia'::text, 'tecnico'::text]));
alter policy mantenimiento_electromedicina_select on public.mantenimiento_electromedicina
  using (fn_rol_en(ARRAY['admin'::text, 'jefe_trafico'::text, 'responsable_farmacia'::text, 'tecnico'::text]));
alter policy mantenimiento_electromedicina_update on public.mantenimiento_electromedicina
  using (fn_rol_en(ARRAY['admin'::text, 'jefe_trafico'::text, 'responsable_farmacia'::text, 'tecnico'::text]))
  with check (fn_rol_en(ARRAY['admin'::text, 'jefe_trafico'::text, 'responsable_farmacia'::text, 'tecnico'::text]));
alter policy movimientos_stock_insert on public.movimientos_stock
  with check (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text, 'tecnico'::text, 'jefe_trafico'::text, 'conductor'::text, 'sanitario'::text]));
alter policy plantilla_items_delete on public.plantilla_equipamiento_items
  using (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text]));
alter policy plantilla_items_insert on public.plantilla_equipamiento_items
  with check (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text]));
alter policy plantilla_items_update on public.plantilla_equipamiento_items
  using (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text]))
  with check (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text]));
alter policy plantillas_equipamiento_insert on public.plantillas_equipamiento
  with check (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text]));
alter policy plantillas_equipamiento_update on public.plantillas_equipamiento
  using (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text]))
  with check (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text]));
alter policy productos_delete on public.productos
  using (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text]));
alter policy productos_insert on public.productos
  with check (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text, 'tecnico'::text]));
alter policy productos_update on public.productos
  using (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text, 'tecnico'::text]))
  with check (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text, 'tecnico'::text]));
alter policy proveedores_delete on public.proveedores
  using (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text]));
alter policy proveedores_insert on public.proveedores
  with check (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text, 'tecnico'::text]));
alter policy proveedores_select on public.proveedores
  using (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text, 'tecnico'::text, 'jefe_trafico'::text]));
alter policy proveedores_update on public.proveedores
  using (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text, 'tecnico'::text]))
  with check (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text, 'tecnico'::text]));
alter policy solicitudes_reposicion_select on public.solicitudes_reposicion
  using (((solicitado_por = ( SELECT auth.uid() AS uid)) OR fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text, 'tecnico'::text])));
alter policy stock_delete on public.stock
  using (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text]));
alter policy stock_insert on public.stock
  with check (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text, 'tecnico'::text]));
alter policy stock_select on public.stock
  using (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text, 'tecnico'::text, 'jefe_trafico'::text]));
alter policy stock_update on public.stock
  using (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text, 'tecnico'::text]))
  with check (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text, 'tecnico'::text]));
alter policy stock_almacen_delete on public.stock_almacen
  using (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text]));
alter policy stock_almacen_insert on public.stock_almacen
  with check (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text, 'tecnico'::text]));
alter policy stock_almacen_select on public.stock_almacen
  using (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text, 'tecnico'::text, 'jefe_trafico'::text]));
alter policy stock_almacen_update on public.stock_almacen
  using (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text, 'tecnico'::text]))
  with check (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text, 'tecnico'::text]));
alter policy stock_vehiculo_delete_extras on public.stock_vehiculo
  using (((origen = 'manual'::text) AND fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text])));
alter policy stock_vehiculo_insert on public.stock_vehiculo
  with check (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text, 'tecnico'::text, 'jefe_trafico'::text, 'conductor'::text, 'sanitario'::text]));
alter policy stock_vehiculo_update on public.stock_vehiculo
  using (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text, 'tecnico'::text, 'jefe_trafico'::text, 'conductor'::text, 'sanitario'::text]))
  with check (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text, 'tecnico'::text, 'jefe_trafico'::text, 'conductor'::text, 'sanitario'::text]));
alter policy transferencias_stock_delete on public.transferencias_stock
  using (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text]));
alter policy transferencias_stock_insert on public.transferencias_stock
  with check (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text, 'tecnico'::text]));
alter policy transferencias_stock_select on public.transferencias_stock
  using (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text, 'tecnico'::text, 'jefe_trafico'::text]));
alter policy transferencias_stock_update on public.transferencias_stock
  using (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text, 'tecnico'::text]))
  with check (fn_rol_en(ARRAY['admin'::text, 'responsable_farmacia'::text, 'tecnico'::text]));

-- Compartidas: se añade responsable_farmacia y jefe_mantenimiento se queda
alter policy items_revision_delete on public.items_revision
  using (fn_rol_en(ARRAY['admin'::text, 'jefe_mantenimiento'::text, 'responsable_farmacia'::text]));
alter policy items_revision_insert on public.items_revision
  with check (fn_rol_en(ARRAY['admin'::text, 'jefe_mantenimiento'::text, 'responsable_farmacia'::text, 'tecnico'::text, 'jefe_trafico'::text, 'conductor'::text, 'sanitario'::text]));
alter policy items_revision_update on public.items_revision
  using (fn_rol_en(ARRAY['admin'::text, 'jefe_mantenimiento'::text, 'responsable_farmacia'::text, 'tecnico'::text, 'jefe_trafico'::text, 'conductor'::text, 'sanitario'::text]))
  with check (fn_rol_en(ARRAY['admin'::text, 'jefe_mantenimiento'::text, 'responsable_farmacia'::text, 'tecnico'::text, 'jefe_trafico'::text, 'conductor'::text, 'sanitario'::text]));
alter policy revisiones_mensuales_delete on public.revisiones_mensuales
  using (fn_rol_en(ARRAY['admin'::text, 'jefe_mantenimiento'::text, 'responsable_farmacia'::text]));
alter policy revisiones_mensuales_insert on public.revisiones_mensuales
  with check (fn_rol_en(ARRAY['admin'::text, 'jefe_mantenimiento'::text, 'responsable_farmacia'::text, 'tecnico'::text, 'jefe_trafico'::text, 'conductor'::text, 'sanitario'::text]));
alter policy revisiones_mensuales_update on public.revisiones_mensuales
  using (fn_rol_en(ARRAY['admin'::text, 'jefe_mantenimiento'::text, 'responsable_farmacia'::text, 'tecnico'::text, 'jefe_trafico'::text, 'conductor'::text, 'sanitario'::text]))
  with check (fn_rol_en(ARRAY['admin'::text, 'jefe_mantenimiento'::text, 'responsable_farmacia'::text, 'tecnico'::text, 'jefe_trafico'::text, 'conductor'::text, 'sanitario'::text]));
alter policy talertas_mantenimiento_select on public.talertas_mantenimiento
  using (fn_rol_en(ARRAY['admin'::text, 'jefe_trafico'::text, 'jefe_mantenimiento'::text, 'responsable_farmacia'::text, 'tecnico'::text]));
alter policy tequipamiento_vehiculo_delete on public.tequipamiento_vehiculo
  using (fn_rol_en(ARRAY['admin'::text, 'jefe_mantenimiento'::text, 'responsable_farmacia'::text]));
alter policy tequipamiento_vehiculo_insert on public.tequipamiento_vehiculo
  with check (fn_rol_en(ARRAY['admin'::text, 'jefe_trafico'::text, 'jefe_mantenimiento'::text, 'responsable_farmacia'::text, 'tecnico'::text]));
alter policy tequipamiento_vehiculo_select on public.tequipamiento_vehiculo
  using (fn_rol_en(ARRAY['admin'::text, 'jefe_trafico'::text, 'jefe_mantenimiento'::text, 'responsable_farmacia'::text, 'tecnico'::text, 'coordinador'::text, 'administrativo'::text]));
alter policy tequipamiento_vehiculo_update on public.tequipamiento_vehiculo
  using (fn_rol_en(ARRAY['admin'::text, 'jefe_trafico'::text, 'jefe_mantenimiento'::text, 'responsable_farmacia'::text, 'tecnico'::text]))
  with check (fn_rol_en(ARRAY['admin'::text, 'jefe_trafico'::text, 'jefe_mantenimiento'::text, 'responsable_farmacia'::text, 'tecnico'::text]));
alter policy tvehiculos_update on public.tvehiculos
  using (fn_rol_en(ARRAY['admin'::text, 'jefe_trafico'::text, 'jefe_mantenimiento'::text, 'responsable_farmacia'::text, 'tecnico'::text, 'administrativo'::text, 'conductor'::text, 'sanitario'::text]))
  with check (fn_rol_en(ARRAY['admin'::text, 'jefe_trafico'::text, 'jefe_mantenimiento'::text, 'responsable_farmacia'::text, 'tecnico'::text, 'administrativo'::text, 'conductor'::text, 'sanitario'::text]));

-- Fotos del equipamiento del vehículo (bucket equipamiento-vehiculos)
alter policy equipamiento_vehiculos_delete on storage.objects
  using ((bucket_id = 'equipamiento-vehiculos'::text)
         AND fn_rol_en(ARRAY['admin'::text, 'jefe_mantenimiento'::text, 'responsable_farmacia'::text]));

-- -------------------------------------------------------------------------------------
-- 6. Transición: el jefe de mantenimiento activo recibe responsable_farmacia como rol extra
--    (se quita cuando haya una persona con el rol principal; ver plan USR-2)
-- -------------------------------------------------------------------------------------
insert into public.usuario_roles (user_id, rol_id, empresa_id)
select u.id, r.id, u.empresa_id
  from public.usuarios u
  join public.roles r on r.nombre = 'responsable_farmacia'
 where u.activo = true and u.rol = 'jefe_mantenimiento'
   and not exists (select 1 from public.usuario_roles ur where ur.user_id = u.id and ur.rol_id = r.id);
