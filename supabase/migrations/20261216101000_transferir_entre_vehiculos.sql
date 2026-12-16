-- =====================================================================================
-- Traspaso de material sanitario de un vehículo a otro (16/12/2026)
--
-- Complementa a fn_transferir_lote_a_vehiculo (almacén → vehículo) y fn_devolver_a_almacen
-- (vehículo → almacén). Mueve unidades de un lote de un vehículo al vehículo destino conservando
-- lote y caducidad, en una sola transacción. Deja dos movimientos enlazados por la misma referencia:
-- la salida en el vehículo origen y la entrada en el destino.
-- =====================================================================================

create or replace function public.fn_transferir_entre_vehiculos(
  p_lote_id uuid,
  p_vehiculo_destino_id uuid,
  p_cantidad integer default null,
  p_motivo text default null
)
returns json
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_lote       stock_vehiculo_lotes%rowtype;
  v_sv         stock_vehiculo%rowtype;
  v_cant       integer;
  v_nueva_ori  integer;
  v_sv_dest    uuid;
  v_ant_dest   integer;
  v_nueva_dest integer;
  v_lote_dest  uuid;
  v_mat_ori    text;
  v_mat_dest   text;
  v_ref        text;
  v_motivo     text;
  v_mov_sal    uuid;
  v_mov_ent    uuid;
begin
  perform fn_sv_exigir_almacen();
  perform fn_exigir_misma_empresa('stock_vehiculo_lotes', p_lote_id);
  perform fn_exigir_misma_empresa('tvehiculos', p_vehiculo_destino_id);

  select matricula into v_mat_dest from tvehiculos where id = p_vehiculo_destino_id;
  if not found then
    raise exception 'Vehículo destino no encontrado' using errcode = 'P0002';
  end if;

  select * into v_lote from stock_vehiculo_lotes where id = p_lote_id for update;
  if not found then
    raise exception 'Lote del vehículo no encontrado' using errcode = 'P0002';
  end if;
  if v_lote.fecha_caducidad is not null and v_lote.fecha_caducidad < current_date then
    raise exception 'El lote está caducado: dalo de baja en vez de traspasarlo' using errcode = '22023';
  end if;

  select * into v_sv from stock_vehiculo where id = v_lote.stock_vehiculo_id for update;
  if v_sv.vehiculo_id = p_vehiculo_destino_id then
    raise exception 'El vehículo destino es el mismo que el de origen' using errcode = '22023';
  end if;
  select matricula into v_mat_ori from tvehiculos where id = v_sv.vehiculo_id;

  v_cant := coalesce(p_cantidad, v_lote.cantidad);
  if v_cant <= 0 or v_cant > v_lote.cantidad then
    raise exception 'Cantidad no válida: % (en el lote hay %)', v_cant, v_lote.cantidad using errcode = '22023';
  end if;

  -- Salida del vehículo origen
  perform fn_svl_restar(p_lote_id, v_cant);
  select cantidad_actual into v_nueva_ori from stock_vehiculo where id = v_sv.id;

  -- Entrada en el vehículo destino (línea de plantilla si la tiene; si no, manual)
  v_sv_dest := fn_sv_linea_destino(p_vehiculo_destino_id, v_sv.producto_id);
  select cantidad_actual into v_ant_dest from stock_vehiculo where id = v_sv_dest;

  insert into stock_vehiculo_lotes (stock_vehiculo_id, lote, fecha_caducidad, cantidad, updated_by)
  values (v_sv_dest, v_lote.lote, v_lote.fecha_caducidad, v_cant, auth.uid())
  on conflict (stock_vehiculo_id, lote, fecha_caducidad)
  do update set cantidad = stock_vehiculo_lotes.cantidad + excluded.cantidad, updated_at = now(),
                updated_by = excluded.updated_by
  returning id into v_lote_dest;

  select cantidad_actual into v_nueva_dest from stock_vehiculo where id = v_sv_dest;

  v_ref := 'TV-' || to_char(now() at time zone 'Europe/Madrid', 'YYYYMMDD-HH24MISS') || '-'
           || substr(replace(gen_random_uuid()::text, '-', ''), 1, 6);
  v_motivo := coalesce(nullif(btrim(p_motivo), ''), 'Traspaso entre vehículos');

  insert into movimientos_stock (
    stock_vehiculo_id, vehiculo_id, vehiculo_destino_id, producto_id, tipo, cantidad, cantidad_anterior,
    cantidad_nueva, motivo, referencia, lote, observaciones, usuario_id
  ) values (
    v_sv.id, v_sv.vehiculo_id, p_vehiculo_destino_id, v_sv.producto_id, 'transferencia', v_cant,
    v_sv.cantidad_actual, v_nueva_ori, v_motivo, v_ref, v_lote.lote,
    'Salida: ' || coalesce(v_mat_ori, '?') || ' → ' || coalesce(v_mat_dest, '?'), auth.uid()
  ) returning id into v_mov_sal;

  insert into movimientos_stock (
    stock_vehiculo_id, vehiculo_id, vehiculo_destino_id, producto_id, tipo, cantidad, cantidad_anterior,
    cantidad_nueva, motivo, referencia, lote, observaciones, usuario_id
  ) values (
    v_sv_dest, p_vehiculo_destino_id, p_vehiculo_destino_id, v_sv.producto_id, 'transferencia', v_cant,
    v_ant_dest, v_nueva_dest, v_motivo, v_ref, v_lote.lote,
    'Entrada: ' || coalesce(v_mat_ori, '?') || ' → ' || coalesce(v_mat_dest, '?'), auth.uid()
  ) returning id into v_mov_ent;

  return json_build_object(
    'success', true,
    'referencia', v_ref,
    'cantidad', v_cant,
    'stock_vehiculo_destino_id', v_sv_dest,
    'lote_vehiculo_destino_id', v_lote_dest,
    'movimiento_salida_id', v_mov_sal,
    'movimiento_entrada_id', v_mov_ent
  );
end;
$$;

revoke all on function public.fn_transferir_entre_vehiculos(uuid, uuid, integer, text) from public, anon;
grant execute on function public.fn_transferir_entre_vehiculos(uuid, uuid, integer, text) to authenticated;
