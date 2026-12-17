-- Farmacia móvil (rediseño Stitch, 16/12/2026)
--  1. Solicitudes de reposición en dos pasos: pendiente → preparada (reserva el lote) → servida (entrega)
--  2. Cambio de botella de oxígeno en una sola operación (vacía a recarga + llena del almacén + lectura al 100 %)
--  3. Baja de stock del almacén (lote caducado o roto)

-- ------------------------------------------------------------------ 1. Estado 'preparada'
alter table public.solicitudes_reposicion drop constraint if exists solicitudes_reposicion_estado_check;
alter table public.solicitudes_reposicion
  add constraint solicitudes_reposicion_estado_check
  check (estado = any (array['pendiente', 'preparada', 'servida', 'rechazada', 'anulada']));

alter table public.solicitudes_reposicion
  add column if not exists prep_stock_id uuid references public.stock(id) on delete set null,
  add column if not exists prep_cantidad integer check (prep_cantidad is null or prep_cantidad > 0),
  add column if not exists prep_motivo_no_fefo text,
  add column if not exists prep_retirar_caducado boolean,
  add column if not exists preparada_por uuid references public.usuarios(id) on delete set null,
  add column if not exists preparada_at timestamptz;

create index if not exists idx_solicitudes_reposicion_prep_stock on public.solicitudes_reposicion (prep_stock_id);
create index if not exists idx_solicitudes_reposicion_preparada_por on public.solicitudes_reposicion (preparada_por);

-- Una sola solicitud abierta (pendiente o preparada) por vehículo y producto
drop index if exists public.solicitudes_reposicion_pendiente_uk;
create unique index solicitudes_reposicion_pendiente_uk on public.solicitudes_reposicion (vehiculo_id, producto_id)
  where estado in ('pendiente', 'preparada');

-- Las altas automáticas (pedido y oxígeno) también consideran abiertas las preparadas
do $$
declare
  f    text;
  d    text;
  orig text;
begin
  foreach f in array array['public.fn_registrar_oxigeno', 'public.fn_solicitar_reposicion_pedido'] loop
    orig := pg_get_functiondef(f::regproc);
    d := replace(orig, 'and estado = ''pendiente'') then', 'and estado in (''pendiente'', ''preparada'')) then');
    if d = orig then
      raise exception 'No se ha podido adaptar %', f;
    end if;
    execute d;
  end loop;
end;
$$;

-- No transferir unidades reservadas por una solicitud preparada
do $$
declare
  orig text := pg_get_functiondef('public.fn_sv_transferir_interno'::regproc);
  d    text;
begin
  d := replace(orig,
    'if v_origen.cantidad_actual < p_cantidad then',
    'if v_origen.cantidad_actual - coalesce(v_origen.cantidad_reservada, 0) < p_cantidad then');
  d := replace(d,
    'Stock insuficiente. Disponible: %, solicitado: %'', v_origen.cantidad_actual, p_cantidad',
    'Stock insuficiente. Disponible: %, solicitado: %'', v_origen.cantidad_actual - coalesce(v_origen.cantidad_reservada, 0), p_cantidad');
  if d = orig then
    raise exception 'No se ha podido adaptar fn_sv_transferir_interno';
  end if;
  execute d;
end;
$$;

-- Libera la reserva de una solicitud preparada (no hace nada en otro estado)
create or replace function public.fn_sr_liberar_reserva(p_id uuid)
returns void
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_sol solicitudes_reposicion%rowtype;
begin
  select * into v_sol from solicitudes_reposicion where id = p_id;
  if found and v_sol.estado = 'preparada' and v_sol.prep_stock_id is not null then
    update stock
       set cantidad_reservada = greatest(coalesce(cantidad_reservada, 0) - coalesce(v_sol.prep_cantidad, 0), 0),
           updated_at = now()
     where id = v_sol.prep_stock_id;
  end if;
end;
$function$;
revoke all on function public.fn_sr_liberar_reserva(uuid) from public, anon, authenticated;

-- Prepara la solicitud: elige lote (FEFO salvo motivo), reserva las unidades y avisa al técnico
create or replace function public.fn_preparar_reposicion(
  p_id uuid,
  p_stock_id uuid,
  p_cantidad integer default null,
  p_motivo_no_fefo text default null,
  p_retirar_caducado boolean default true
)
returns void
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_sol  solicitudes_reposicion%rowtype;
  v_st   stock%rowtype;
  v_cant integer;
  v_fefo uuid;
begin
  perform fn_sv_exigir_almacen();
  perform fn_exigir_misma_empresa('solicitudes_reposicion', p_id);
  perform fn_exigir_misma_empresa('stock', p_stock_id);

  select * into v_sol from solicitudes_reposicion where id = p_id for update;
  if not found then
    raise exception 'Solicitud no encontrada' using errcode = 'P0002';
  end if;
  if v_sol.estado <> 'pendiente' then
    raise exception 'La solicitud ya está %', v_sol.estado using errcode = '22023';
  end if;
  v_cant := coalesce(p_cantidad, v_sol.cantidad);
  if v_cant is null or v_cant <= 0 then
    raise exception 'Cantidad no válida: %', v_cant using errcode = '22023';
  end if;

  select * into v_st from stock where id = p_stock_id and activo for update;
  if not found then
    raise exception 'Lote del almacén no encontrado o inactivo' using errcode = 'P0002';
  end if;
  if v_st.id_producto is distinct from v_sol.producto_id then
    raise exception 'El lote del almacén es de otro producto' using errcode = '22023';
  end if;
  if v_st.fecha_caducidad is not null and v_st.fecha_caducidad < current_date then
    raise exception 'El lote % del almacén está caducado', coalesce(v_st.lote, '(sin lote)') using errcode = '22023';
  end if;
  if v_st.cantidad_actual - coalesce(v_st.cantidad_reservada, 0) < v_cant then
    raise exception 'Stock insuficiente. Disponible: %, solicitado: %',
      v_st.cantidad_actual - coalesce(v_st.cantidad_reservada, 0), v_cant using errcode = '22023';
  end if;

  v_fefo := fn_lote_fefo(v_st.id_producto, v_st.id_almacen);
  if v_fefo is distinct from p_stock_id
     and (select s.fecha_caducidad from stock s where s.id = v_fefo) is distinct from v_st.fecha_caducidad
     and nullif(btrim(p_motivo_no_fefo), '') is null then
    raise exception 'Hay un lote que caduca antes: indica el motivo para usar este' using errcode = '22023', hint = 'FEFO';
  end if;

  update stock
     set cantidad_reservada = coalesce(cantidad_reservada, 0) + v_cant, updated_at = now(),
         updated_by = coalesce(auth.uid(), updated_by)
   where id = p_stock_id;

  update solicitudes_reposicion
     set estado = 'preparada', prep_stock_id = p_stock_id, prep_cantidad = v_cant,
         prep_motivo_no_fefo = nullif(btrim(p_motivo_no_fefo), ''), prep_retirar_caducado = coalesce(p_retirar_caducado, true),
         preparada_por = auth.uid(), preparada_at = now(), updated_at = now()
   where id = p_id;

  perform fn_sr_avisar_solicitante(p_id, 'Reposición preparada', fn_sr_descripcion(p_id) || ' · lista para recoger');
end;
$function$;

-- Entrega lo preparado: mueve el stock al vehículo con el lote y las unidades reservadas
create or replace function public.fn_entregar_reposicion(p_id uuid)
returns json
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_sol solicitudes_reposicion%rowtype;
begin
  perform fn_sv_exigir_almacen();
  perform fn_exigir_misma_empresa('solicitudes_reposicion', p_id);
  select * into v_sol from solicitudes_reposicion where id = p_id;
  if not found then
    raise exception 'Solicitud no encontrada' using errcode = 'P0002';
  end if;
  if v_sol.estado <> 'preparada' or v_sol.prep_stock_id is null then
    raise exception 'La solicitud no está preparada' using errcode = '22023';
  end if;
  return fn_servir_reposicion(p_id, v_sol.prep_stock_id, v_sol.prep_cantidad, v_sol.prep_motivo_no_fefo,
                              coalesce(v_sol.prep_retirar_caducado, true));
end;
$function$;

-- Servir: admite pendiente o preparada (libera la reserva antes de mover el stock)
create or replace function public.fn_servir_reposicion(
  p_id uuid,
  p_stock_id uuid,
  p_cantidad integer default null,
  p_motivo_no_fefo text default null,
  p_retirar_caducado boolean default true
)
returns json
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_sol      solicitudes_reposicion%rowtype;
  v_producto uuid;
  v_lote     stock_vehiculo_lotes%rowtype;
  v_baja     uuid;
  v_entrada  json;
begin
  perform fn_sv_exigir_almacen();
  perform fn_exigir_misma_empresa('solicitudes_reposicion', p_id);

  select * into v_sol from solicitudes_reposicion where id = p_id for update;
  if not found then
    raise exception 'Solicitud no encontrada' using errcode = 'P0002';
  end if;
  if v_sol.estado not in ('pendiente', 'preparada') then
    raise exception 'La solicitud ya está %', v_sol.estado using errcode = '22023';
  end if;
  select id_producto into v_producto from stock where id = p_stock_id;
  if v_producto is distinct from v_sol.producto_id then
    raise exception 'El lote del almacén es de otro producto' using errcode = '22023';
  end if;

  perform fn_sr_liberar_reserva(p_id);

  if p_retirar_caducado and v_sol.lote_vehiculo_id is not null then
    select * into v_lote from stock_vehiculo_lotes where id = v_sol.lote_vehiculo_id;
    if found and v_lote.cantidad > 0 and v_lote.fecha_caducidad < current_date then
      v_baja := fn_sv_baja_interna(v_lote.id, null,
                                   'Reposición: retirada del lote ' || coalesce(v_lote.lote, '(sin lote)'));
    end if;
  end if;

  v_entrada := fn_sv_transferir_interno(p_stock_id, v_sol.vehiculo_id, coalesce(p_cantidad, v_sol.cantidad),
                                        'Solicitud de reposición', p_motivo_no_fefo, true);

  update solicitudes_reposicion
     set estado = 'servida', resuelto_por = auth.uid(), resuelta_at = now(), updated_at = now(),
         movimiento_id = (v_entrada ->> 'movimiento_id')::uuid,
         stock_vehiculo_id = (v_entrada ->> 'stock_vehiculo_id')::uuid
   where id = p_id;

  perform fn_sr_avisar_solicitante(p_id, 'Reposición servida', fn_sr_descripcion(p_id));
  return json_build_object('success', true, 'baja_movimiento_id', v_baja, 'entrada', v_entrada);
end;
$function$;

create or replace function public.fn_rechazar_reposicion(p_id uuid, p_motivo text)
returns void
language plpgsql
security definer
set search_path to 'public'
as $function$
begin
  perform fn_sv_exigir_almacen();
  perform fn_exigir_misma_empresa('solicitudes_reposicion', p_id);
  if nullif(btrim(p_motivo), '') is null then
    raise exception 'Indica el motivo del rechazo' using errcode = '22023';
  end if;
  perform fn_sr_liberar_reserva(p_id);
  update solicitudes_reposicion
     set estado = 'rechazada', motivo_rechazo = btrim(p_motivo), resuelto_por = auth.uid(), resuelta_at = now(),
         updated_at = now()
   where id = p_id and estado in ('pendiente', 'preparada');
  if not found then
    raise exception 'La solicitud no existe o ya está resuelta' using errcode = '22023';
  end if;
  perform fn_sr_avisar_solicitante(p_id, 'Reposición rechazada', fn_sr_descripcion(p_id) || ' · ' || btrim(p_motivo));
end;
$function$;

create or replace function public.fn_atender_reposicion_sin_almacen(p_id uuid, p_nota text)
returns void
language plpgsql
security definer
set search_path to 'public'
as $function$
begin
  perform fn_sv_exigir_almacen();
  perform fn_exigir_misma_empresa('solicitudes_reposicion', p_id);
  if nullif(btrim(p_nota), '') is null then
    raise exception 'Indica cómo se ha atendido la solicitud' using errcode = '22023';
  end if;
  perform fn_sr_liberar_reserva(p_id);
  update solicitudes_reposicion
     set estado = 'servida', nota_resolucion = btrim(p_nota), resuelto_por = auth.uid(), resuelta_at = now(),
         updated_at = now()
   where id = p_id and estado in ('pendiente', 'preparada');
  if not found then
    raise exception 'La solicitud no existe o ya está resuelta' using errcode = '22023';
  end if;
  perform fn_sr_avisar_solicitante(p_id, 'Reposición atendida', fn_sr_descripcion(p_id) || ' · ' || btrim(p_nota));
end;
$function$;

-- ------------------------------------------------------------------ 2. Cambio de botella de oxígeno
create or replace function public.fn_cambiar_botella_oxigeno(
  p_stock_vehiculo_id uuid,
  p_posicion integer,
  p_stock_id uuid,
  p_motivo_no_fefo text default null
)
returns json
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_sv      stock_vehiculo%rowtype;
  v_st      stock%rowtype;
  v_lote    stock_vehiculo_lotes%rowtype;
  v_baja    uuid;
  v_entrada json;
  v_sol     solicitudes_reposicion%rowtype;
begin
  perform fn_sv_exigir_almacen();
  perform fn_exigir_misma_empresa('stock_vehiculo', p_stock_vehiculo_id);
  perform fn_exigir_misma_empresa('stock', p_stock_id);

  select * into v_sv from stock_vehiculo where id = p_stock_vehiculo_id for update;
  if not found then
    raise exception 'Botella no encontrada' using errcode = 'P0002';
  end if;
  if not exists (select 1 from productos p where p.id = v_sv.producto_id
                  and p.categoria::text = 'GASES_MEDICINALES' and p.nombre ilike 'BOTELLA%') then
    raise exception 'El material no es una botella de gas medicinal' using errcode = '22023';
  end if;
  select * into v_st from stock where id = p_stock_id;
  if v_st.id_producto is distinct from v_sv.producto_id then
    raise exception 'La botella del almacén es de otro tipo' using errcode = '22023';
  end if;
  if p_posicion is null or p_posicion < 1 or p_posicion > least(greatest(v_sv.cantidad_actual, 1), 20) then
    raise exception 'Posición de botella no válida: %', p_posicion using errcode = '22023';
  end if;

  -- La vacía sale del vehículo (va a recarga)
  select * into v_lote from stock_vehiculo_lotes
   where stock_vehiculo_id = v_sv.id and cantidad > 0
   order by fecha_caducidad nulls last, created_at
   limit 1;
  if found then
    v_baja := fn_sv_baja_interna(v_lote.id, 1, 'Cambio de botella: n.º ' || p_posicion || ' vacía a recarga');
  end if;

  -- La llena entra desde el almacén
  v_entrada := fn_sv_transferir_interno(p_stock_id, v_sv.vehiculo_id, 1, 'Cambio de botella de oxígeno',
                                        p_motivo_no_fefo, true);

  insert into lecturas_oxigeno (vehiculo_id, stock_vehiculo_id, producto_id, posicion, nivel_pct)
  values (v_sv.vehiculo_id, (v_entrada ->> 'stock_vehiculo_id')::uuid, v_sv.producto_id, p_posicion, 100);

  -- Cierra la solicitud de oxígeno bajo de esa botella, si la había
  select * into v_sol from solicitudes_reposicion
   where vehiculo_id = v_sv.vehiculo_id and producto_id = v_sv.producto_id and estado in ('pendiente', 'preparada')
   for update;
  if found then
    perform fn_sr_liberar_reserva(v_sol.id);
    update solicitudes_reposicion
       set estado = 'servida', nota_resolucion = 'Botella n.º ' || p_posicion || ' cambiada por una llena',
           resuelto_por = auth.uid(), resuelta_at = now(), updated_at = now(),
           movimiento_id = (v_entrada ->> 'movimiento_id')::uuid
     where id = v_sol.id;
    perform fn_sr_avisar_solicitante(v_sol.id, 'Botella cambiada', fn_sr_descripcion(v_sol.id));
  end if;

  return json_build_object('success', true, 'baja_movimiento_id', v_baja, 'entrada', v_entrada,
                           'solicitud_cerrada', v_sol.id);
end;
$function$;

-- ------------------------------------------------------------------ 3. Baja de stock del almacén
create or replace function public.fn_baja_stock_almacen(
  p_stock_id uuid,
  p_cantidad integer default null,
  p_motivo text default null
)
returns json
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_st    stock%rowtype;
  v_libre integer;
  v_cant  integer;
  v_mov   uuid;
begin
  perform fn_sv_exigir_almacen();
  perform fn_exigir_misma_empresa('stock', p_stock_id);

  select * into v_st from stock where id = p_stock_id and activo for update;
  if not found then
    raise exception 'Lote del almacén no encontrado o inactivo' using errcode = 'P0002';
  end if;
  v_libre := floor(v_st.cantidad_actual - coalesce(v_st.cantidad_reservada, 0))::integer;
  v_cant := coalesce(p_cantidad, v_libre);
  if v_cant is null or v_cant <= 0 then
    raise exception 'No hay unidades que dar de baja' using errcode = '22023';
  end if;
  if v_cant > v_libre then
    raise exception 'Solo hay % uds libres (el resto está reservado)', v_libre using errcode = '22023';
  end if;

  update stock
     set cantidad_actual = cantidad_actual - v_cant, updated_at = now(), updated_by = coalesce(auth.uid(), updated_by)
   where id = p_stock_id;

  insert into movimientos_stock (id_almacen_origen, producto_id, tipo, cantidad, cantidad_anterior, cantidad_nueva,
                                 motivo, lote, usuario_id)
  values (v_st.id_almacen, v_st.id_producto, 'caducidad', v_cant, floor(v_st.cantidad_actual)::integer,
          floor(v_st.cantidad_actual - v_cant)::integer,
          coalesce(nullif(btrim(p_motivo), ''),
                   case when v_st.fecha_caducidad < current_date then 'Baja por caducidad' else 'Baja de almacén' end),
          v_st.lote, auth.uid())
  returning id into v_mov;

  return json_build_object('success', true, 'movimiento_id', v_mov, 'cantidad', v_cant);
end;
$function$;

grant execute on function public.fn_preparar_reposicion(uuid, uuid, integer, text, boolean) to authenticated;
grant execute on function public.fn_entregar_reposicion(uuid) to authenticated;
grant execute on function public.fn_cambiar_botella_oxigeno(uuid, integer, uuid, text) to authenticated;
grant execute on function public.fn_baja_stock_almacen(uuid, integer, text) to authenticated;
revoke execute on function public.fn_preparar_reposicion(uuid, uuid, integer, text, boolean) from anon;
revoke execute on function public.fn_entregar_reposicion(uuid) from anon;
revoke execute on function public.fn_cambiar_botella_oxigeno(uuid, integer, uuid, text) from anon;
revoke execute on function public.fn_baja_stock_almacen(uuid, integer, text) from anon;
