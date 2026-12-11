-- Fase 2 (pendiente): una sola fila manual por vehículo y producto.
-- Con los lotes en stock_vehiculo_lotes ya no hace falta una fila por lote; el índice evita duplicados por carrera.

create unique index if not exists uq_stock_vehiculo_manual
  on public.stock_vehiculo (vehiculo_id, producto_id)
  where plantilla_item_id is null;

-- Línea destino (plantilla o manual) de un producto en un vehículo; segura ante inserciones concurrentes
create or replace function public.fn_sv_linea_destino(p_vehiculo_id uuid, p_producto_id uuid)
returns uuid
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_id uuid;
begin
  select id into v_id
    from stock_vehiculo
   where vehiculo_id = p_vehiculo_id and producto_id = p_producto_id
   order by excluido, (plantilla_item_id is null), id
   limit 1
   for update;
  if v_id is null then
    insert into stock_vehiculo (vehiculo_id, producto_id, cantidad_actual, origen, updated_by)
    values (p_vehiculo_id, p_producto_id, 0, 'manual', auth.uid())
    on conflict (vehiculo_id, producto_id) where plantilla_item_id is null do nothing
    returning id into v_id;
    if v_id is null then
      select id into v_id
        from stock_vehiculo
       where vehiculo_id = p_vehiculo_id and producto_id = p_producto_id and plantilla_item_id is null
       for update;
    end if;
  end if;
  return v_id;
end;
$$;

-- Movimiento de stock de vehículo (app móvil, caducidades): ahora trabaja sobre el lote de la línea,
-- no crea una fila de stock_vehiculo por lote. Misma firma y misma respuesta.
create or replace function public.registrar_movimiento_stock(
  p_vehiculo_id uuid,
  p_producto_id uuid,
  p_tipo character varying,
  p_cantidad integer,
  p_motivo text default null,
  p_lote character varying default null,
  p_fecha_caducidad date default null,
  p_usuario_id uuid default null
)
returns json
language plpgsql
security definer
set search_path to 'public', 'pg_temp'
as $$
declare
  v_usuario uuid := auth.uid();
  v_lote text := nullif(btrim(p_lote), '');
  v_stock_id uuid;
  v_lote_id uuid;
  v_cantidad_anterior int;
  v_cantidad_nueva int;
  v_tipo_tabla varchar;
begin
  perform public.fn_exigir_misma_empresa('tvehiculos', p_vehiculo_id);
  if v_usuario is null or public.fn_rol_actual() is null then
    raise exception 'Permiso denegado: usuario no autorizado' using errcode = '42501';
  end if;

  if p_tipo not in ('entrada', 'ajuste_positivo', 'salida', 'caducidad', 'ajuste_negativo', 'ajuste') then
    raise exception 'Tipo de movimiento no válido: %', p_tipo using errcode = '22023';
  end if;

  if p_cantidad is null or p_cantidad < 0 or (p_cantidad = 0 and p_tipo <> 'ajuste') then
    raise exception 'Cantidad no válida: %', p_cantidad using errcode = '22023';
  end if;

  v_tipo_tabla := case when p_tipo like 'ajuste%' then 'ajuste' else p_tipo end;
  v_stock_id := public.fn_sv_linea_destino(p_vehiculo_id, p_producto_id);

  select id, cantidad into v_lote_id, v_cantidad_anterior
    from stock_vehiculo_lotes
   where stock_vehiculo_id = v_stock_id and lote is not distinct from v_lote
   order by (fecha_caducidad is not distinct from p_fecha_caducidad) desc, fecha_caducidad nulls last
   limit 1
   for update;
  v_cantidad_anterior := coalesce(v_cantidad_anterior, 0);

  if p_tipo in ('entrada', 'ajuste_positivo') then
    v_cantidad_nueva := v_cantidad_anterior + p_cantidad;
  elsif p_tipo in ('salida', 'caducidad', 'ajuste_negativo') then
    v_cantidad_nueva := greatest(0, v_cantidad_anterior - p_cantidad);
  else
    v_cantidad_nueva := p_cantidad;
  end if;

  if v_lote_id is null then
    if v_cantidad_nueva > 0 then
      insert into stock_vehiculo_lotes (stock_vehiculo_id, lote, fecha_caducidad, cantidad, updated_by)
      values (v_stock_id, v_lote, p_fecha_caducidad, v_cantidad_nueva, v_usuario);
    end if;
  elsif v_cantidad_nueva = 0 then
    delete from stock_vehiculo_lotes where id = v_lote_id;
  else
    update stock_vehiculo_lotes
       set cantidad = v_cantidad_nueva,
           fecha_caducidad = coalesce(p_fecha_caducidad, fecha_caducidad),
           updated_at = now(),
           updated_by = v_usuario
     where id = v_lote_id;
  end if;

  insert into movimientos_stock (
    stock_vehiculo_id, vehiculo_id, producto_id,
    tipo, cantidad, cantidad_anterior, cantidad_nueva,
    motivo, lote, usuario_id
  ) values (
    v_stock_id, p_vehiculo_id, p_producto_id,
    v_tipo_tabla, p_cantidad, v_cantidad_anterior, v_cantidad_nueva,
    p_motivo, v_lote, v_usuario
  );

  return json_build_object(
    'success', true,
    'stock_id', v_stock_id,
    'cantidad_anterior', v_cantidad_anterior,
    'cantidad_nueva', v_cantidad_nueva
  );
end;
$$;

-- Silla eléctrica: reutiliza la fila manual excluida si existe (antes podía duplicarla)
create or replace function public.fn_set_silla_electrica(p_vehiculo_ids uuid[], p_tiene boolean)
returns void
language plpgsql
set search_path to 'public'
as $$
declare
  v_producto uuid;
  v_vehiculo uuid;
  v_fila uuid;
begin
  select id into v_producto
    from productos
   where upper(nombre) = 'SILLA SUBE-ESCALERAS ELÉCTRICA'
   limit 1;
  if v_producto is null then
    raise exception 'No existe el producto SILLA SUBE-ESCALERAS ELÉCTRICA';
  end if;

  foreach v_vehiculo in array p_vehiculo_ids loop
    if p_tiene then
      select id into v_fila
        from stock_vehiculo
       where vehiculo_id = v_vehiculo and producto_id = v_producto and not excluido
       order by (plantilla_item_id is null), updated_at desc nulls last
       limit 1;
      if v_fila is null then
        insert into stock_vehiculo (vehiculo_id, producto_id, cantidad_actual, origen)
        values (v_vehiculo, v_producto, 1, 'manual')
        on conflict (vehiculo_id, producto_id) where plantilla_item_id is null
        do update set excluido = false, cantidad_actual = greatest(stock_vehiculo.cantidad_actual, 1);
      else
        update stock_vehiculo
           set cantidad_actual = 1
         where id = v_fila and cantidad_actual < 1;
      end if;
    else
      update stock_vehiculo
         set cantidad_actual = 0
       where vehiculo_id = v_vehiculo and producto_id = v_producto and cantidad_actual <> 0;
    end if;
  end loop;
end;
$$;
