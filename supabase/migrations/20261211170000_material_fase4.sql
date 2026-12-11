-- Material y caducidades · Fase 4 (docs/plans/material_caducidades_fase4.md)
-- (productos es un catálogo sin empresa_id)
-- D1 limpieza de tablas antiguas · D2/D3 recepción de compra · D4/D5 consumo por servicio · D6 checklist ↔ producto

-- ─── D1 · Limpieza ─────────────────────────────────────────────────────────────────────────────────────────────
drop trigger if exists trg_actualizar_stock_desde_entrada on public.detalle_entradas_almacen;
drop function if exists public.actualizar_stock_desde_entrada();

do $$
declare r record;
begin
  for r in select p.oid::regprocedure as f from pg_proc p join pg_namespace n on n.oid = p.pronamespace
            where n.nspname = 'public' and p.proname = 'generar_alertas_stock' loop
    execute 'drop function ' || r.f;
  end loop;
end $$;

drop view if exists public.v_resumen_alertas_vehiculo;
drop table if exists public.alertas_stock;
drop table if exists public.stock_almacen;

-- ─── Causa "consumo" ─────────────────────────────────────────────────────────────────────────────────────────
do $$
declare v_con text;
begin
  select conname into v_con from pg_constraint
   where conrelid = 'public.solicitudes_reposicion'::regclass and contype = 'c'
     and pg_get_constraintdef(oid) ilike '%causa%';
  if v_con is not null then
    execute format('alter table public.solicitudes_reposicion drop constraint %I', v_con);
  end if;
end $$;

alter table public.solicitudes_reposicion add constraint solicitudes_reposicion_causa_check
  check (causa = any (array['caducidad', 'falta', 'deterioro', 'oxigeno_bajo', 'consumo', 'otro']));

create or replace function public.fn_solicitar_reposicion_pedido(p_vehiculo_id uuid, p_lineas jsonb,
                                                                 p_observaciones text default null)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_pedido   uuid := gen_random_uuid();
  v_linea    jsonb;
  v_producto uuid;
  v_cantidad integer;
  v_causa    text;
  v_sv       uuid;
  v_id       uuid;
  v_nombre   text;
  v_creadas  jsonb := '[]'::jsonb;
  v_omitidas jsonb := '[]'::jsonb;
  v_resumen  text := '';
  v_matricula text;
begin
  perform fn_exigir_misma_empresa('tvehiculos', p_vehiculo_id);
  if auth.uid() is null or fn_rol_actual() is null then
    raise exception 'Permiso denegado' using errcode = '42501';
  end if;
  if p_lineas is null or jsonb_typeof(p_lineas) <> 'array' or jsonb_array_length(p_lineas) = 0 then
    raise exception 'El pedido no tiene líneas' using errcode = '22023';
  end if;
  if jsonb_array_length(p_lineas) > 100 then
    raise exception 'Demasiadas líneas en el pedido (máx. 100)' using errcode = '22023';
  end if;
  select matricula into v_matricula from tvehiculos where id = p_vehiculo_id;
  if v_matricula is null then
    raise exception 'Vehículo no encontrado' using errcode = 'P0002';
  end if;

  for v_linea in select * from jsonb_array_elements(p_lineas) loop
    v_producto := nullif(v_linea ->> 'producto_id', '')::uuid;
    v_cantidad := (v_linea ->> 'cantidad')::integer;
    v_causa := coalesce(nullif(v_linea ->> 'causa', ''), 'falta');

    select upper(nombre) into v_nombre from productos where id = v_producto and activo;
    if v_nombre is null then
      raise exception 'Producto no válido: %', v_producto using errcode = '22023';
    end if;
    if v_cantidad is null or v_cantidad <= 0 or v_cantidad > 999 then
      raise exception 'Cantidad no válida para %: %', v_nombre, v_cantidad using errcode = '22023';
    end if;
    if v_causa not in ('caducidad', 'falta', 'deterioro', 'oxigeno_bajo', 'consumo', 'otro') then
      raise exception 'Causa no válida: %', v_causa using errcode = '22023';
    end if;

    if exists (select 1 from solicitudes_reposicion
                where vehiculo_id = p_vehiculo_id and producto_id = v_producto and estado = 'pendiente') then
      v_omitidas := v_omitidas || jsonb_build_object('producto_id', v_producto, 'producto', v_nombre,
                                                     'motivo', 'Ya hay una solicitud pendiente');
      continue;
    end if;

    select id into v_sv from stock_vehiculo
     where vehiculo_id = p_vehiculo_id and producto_id = v_producto
     order by excluido, (plantilla_item_id is null), id
     limit 1;

    insert into solicitudes_reposicion (vehiculo_id, producto_id, stock_vehiculo_id, cantidad, causa, observaciones,
                                        pedido_id)
    values (p_vehiculo_id, v_producto, v_sv, v_cantidad, v_causa, nullif(btrim(p_observaciones), ''), v_pedido)
    returning id into v_id;

    v_creadas := v_creadas || jsonb_build_object('id', v_id, 'producto_id', v_producto, 'producto', v_nombre,
                                                 'cantidad', v_cantidad);
    v_resumen := v_resumen || case when v_resumen = '' then '' else ', ' end || v_nombre || ' ×' || v_cantidad;
  end loop;

  if jsonb_array_length(v_creadas) > 0 then
    perform crear_notificacion_farmacia(
      'reposicion_solicitada',
      'Pedido de material · ' || v_matricula,
      left(jsonb_array_length(v_creadas) || ' producto(s): ' || v_resumen, 400),
      'solicitud_reposicion',
      (v_creadas -> 0 ->> 'id'),
      jsonb_build_object('vehiculo_id', p_vehiculo_id, 'pedido_id', v_pedido, 'lineas', jsonb_array_length(v_creadas)),
      auth.uid()
    );
  end if;

  return json_build_object(
    'pedido_id', case when jsonb_array_length(v_creadas) > 0 then v_pedido end,
    'creadas', v_creadas,
    'omitidas', v_omitidas
  );
end;
$$;

-- ─── D2/D3 · Recepción de compra ─────────────────────────────────────────────────────────────────────────────
-- p_lineas: [{producto_id, cantidad, lote?, fecha_caducidad?, numero_serie?, precio_unitario?}]
create or replace function public.fn_recepcionar_compra(
  p_proveedor_id uuid,
  p_numero_factura text,
  p_fecha_factura date,
  p_lineas jsonb,
  p_observaciones text default null,
  p_almacen_id uuid default null
)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_almacen  uuid;
  v_entrada  uuid;
  v_numero   text;
  v_linea    jsonb;
  v_prod     productos%rowtype;
  v_cantidad integer;
  v_lote     text;
  v_cad      date;
  v_serie    text;
  v_precio   numeric;
  v_stock    uuid;
  v_anterior numeric;
  v_nueva    numeric;
  v_unidades integer := 0;
  v_lineas   integer := 0;
begin
  if coalesce(fn_rol_en(array['admin', 'responsable_farmacia']), false) = false then
    raise exception 'Permiso denegado: solo farmacia o administración' using errcode = '42501';
  end if;
  perform fn_exigir_misma_empresa('proveedores', p_proveedor_id);
  if p_lineas is null or jsonb_typeof(p_lineas) <> 'array' or jsonb_array_length(p_lineas) = 0 then
    raise exception 'La recepción no tiene líneas' using errcode = '22023';
  end if;
  if jsonb_array_length(p_lineas) > 200 then
    raise exception 'Demasiadas líneas (máx. 200)' using errcode = '22023';
  end if;

  v_almacen := coalesce(p_almacen_id,
                        (select id from almacenes where empresa_id = fn_mi_empresa_id() order by nombre, id limit 1));
  if v_almacen is null then
    raise exception 'La empresa no tiene almacén' using errcode = 'P0002';
  end if;
  perform fn_exigir_misma_empresa('almacenes', v_almacen);

  insert into entradas_almacen (numero_entrada, tipo, proveedor_id, numero_factura, fecha_factura, fecha_entrada,
                                recibido_por, observaciones, estado)
  values (null, 'compra', p_proveedor_id, nullif(btrim(p_numero_factura), ''), p_fecha_factura, current_date,
          auth.uid(), nullif(btrim(p_observaciones), ''), 'recibida')
  returning id, numero_entrada into v_entrada, v_numero;

  for v_linea in select * from jsonb_array_elements(p_lineas) loop
    select * into v_prod from productos where id = nullif(v_linea ->> 'producto_id', '')::uuid and activo;
    if not found then
      raise exception 'Producto no válido: %', v_linea ->> 'producto_id' using errcode = '22023';
    end if;
    v_cantidad := (v_linea ->> 'cantidad')::integer;
    v_lote := nullif(btrim(v_linea ->> 'lote'), '');
    v_cad := nullif(v_linea ->> 'fecha_caducidad', '')::date;
    v_serie := nullif(btrim(v_linea ->> 'numero_serie'), '');
    v_precio := nullif(v_linea ->> 'precio_unitario', '')::numeric;

    if v_cantidad is null or v_cantidad <= 0 or v_cantidad > 99999 then
      raise exception 'Cantidad no válida para %', upper(v_prod.nombre) using errcode = '22023';
    end if;
    if coalesce(v_prod.lote_obligatorio, false) and v_lote is null then
      raise exception '% exige lote', upper(v_prod.nombre) using errcode = '22023';
    end if;
    if coalesce(v_prod.numero_serie_obligatorio, false) then
      if v_serie is null then
        raise exception '% exige número de serie', upper(v_prod.nombre) using errcode = '22023';
      end if;
      if v_cantidad <> 1 then
        raise exception 'Con número de serie cada línea es una unidad (%)', upper(v_prod.nombre)
          using errcode = '22023';
      end if;
      if exists (select 1 from stock where id_producto = v_prod.id and numero_serie = v_serie and cantidad_actual > 0) then
        raise exception 'El número de serie % ya está en stock', v_serie using errcode = '23505';
      end if;
    end if;
    if v_precio is not null and v_precio < 0 then
      raise exception 'Precio no válido para %', upper(v_prod.nombre) using errcode = '22023';
    end if;

    insert into detalle_entradas_almacen (entrada_id, producto_id, cantidad, lote, fecha_caducidad, precio_unitario,
                                          precio_total)
    values (v_entrada, v_prod.id, v_cantidad, v_lote, v_cad, v_precio, v_precio * v_cantidad);

    select id, cantidad_actual into v_stock, v_anterior from stock
     where id_almacen = v_almacen and id_producto = v_prod.id
       and lote is not distinct from v_lote and numero_serie is not distinct from v_serie
     for update;

    if v_stock is null then
      v_anterior := 0;
      insert into stock (id_almacen, id_producto, cantidad_actual, lote, fecha_caducidad, numero_serie,
                         precio_unitario, proveedor_id, numero_factura, fecha_entrada, activo, updated_by)
      values (v_almacen, v_prod.id, v_cantidad, v_lote, v_cad, v_serie, v_precio, p_proveedor_id,
              nullif(btrim(p_numero_factura), ''), current_date, true, auth.uid())
      returning id, cantidad_actual into v_stock, v_nueva;
    else
      update stock
         set cantidad_actual = cantidad_actual + v_cantidad,
             fecha_caducidad = coalesce(fecha_caducidad, v_cad),
             precio_unitario = coalesce(v_precio, precio_unitario),
             proveedor_id = coalesce(p_proveedor_id, proveedor_id),
             numero_factura = coalesce(nullif(btrim(p_numero_factura), ''), numero_factura),
             fecha_entrada = current_date, activo = true, updated_at = now(), updated_by = auth.uid()
       where id = v_stock
      returning cantidad_actual into v_nueva;
    end if;

    insert into movimientos_stock (producto_id, tipo, cantidad, cantidad_anterior, cantidad_nueva, motivo, referencia,
                                   id_almacen_destino, lote, numero_serie, usuario_id, observaciones)
    values (v_prod.id, 'entrada', v_cantidad, v_anterior::integer, v_nueva::integer, 'Recepción de compra', v_numero,
            v_almacen, v_lote, v_serie, auth.uid(), nullif(btrim(p_numero_factura), ''));

    v_stock := null;
    v_unidades := v_unidades + v_cantidad;
    v_lineas := v_lineas + 1;
  end loop;

  return json_build_object('entrada_id', v_entrada, 'numero_entrada', v_numero, 'lineas', v_lineas,
                           'unidades', v_unidades);
end;
$$;

-- ─── D4/D5 · Consumo de material en un servicio ──────────────────────────────────────────────────────────────
-- p_lineas: [{stock_vehiculo_id, cantidad}] · se descuenta por FEFO de stock_vehiculo_lotes
create or replace function public.fn_consumir_material_servicio(
  p_traslado_id uuid,
  p_lineas jsonb,
  p_pedir_reposicion boolean default true,
  p_observaciones text default null
)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_tr        traslados%rowtype;
  v_personal  uuid := fn_mi_personal_id();
  v_linea     jsonb;
  v_sv        stock_vehiculo%rowtype;
  v_nombre    text;
  v_cantidad  integer;
  v_resto     integer;
  v_lote      record;
  v_toma      integer;
  v_anterior  integer;
  v_nueva     integer;
  v_consumos  jsonb := '[]'::jsonb;
  v_pedido    jsonb := '[]'::jsonb;
  v_resultado json;
  v_motivo    text;
begin
  perform fn_exigir_misma_empresa('traslados', p_traslado_id);
  select * into v_tr from traslados where id = p_traslado_id;
  if not found then
    raise exception 'Traslado no encontrado' using errcode = 'P0002';
  end if;
  if v_tr.id_vehiculo is null then
    raise exception 'El traslado no tiene vehículo asignado' using errcode = '22023';
  end if;
  if auth.uid() is null or not (
       (v_personal is not null and (v_tr.id_conductor = v_personal or v_personal = any (coalesce(v_tr.personal_asignado, '{}'))))
       or coalesce(fn_rol_en(array['admin', 'coordinador', 'responsable_farmacia', 'tecnico']), false)) then
    raise exception 'Permiso denegado: solo la tripulación del servicio' using errcode = '42501';
  end if;
  if p_lineas is null or jsonb_typeof(p_lineas) <> 'array' or jsonb_array_length(p_lineas) = 0 then
    raise exception 'No hay material que registrar' using errcode = '22023';
  end if;
  if jsonb_array_length(p_lineas) > 100 then
    raise exception 'Demasiadas líneas (máx. 100)' using errcode = '22023';
  end if;

  v_motivo := 'Consumo en servicio' || coalesce(' ' || v_tr.codigo, '');

  for v_linea in select * from jsonb_array_elements(p_lineas) loop
    select * into v_sv from stock_vehiculo
     where id = nullif(v_linea ->> 'stock_vehiculo_id', '')::uuid and vehiculo_id = v_tr.id_vehiculo
     for update;
    if not found then
      raise exception 'Material no válido para este vehículo' using errcode = '22023';
    end if;
    select upper(nombre) into v_nombre from productos where id = v_sv.producto_id;
    v_cantidad := (v_linea ->> 'cantidad')::integer;
    if v_cantidad is null or v_cantidad <= 0 or v_cantidad > 999 then
      raise exception 'Cantidad no válida para %', v_nombre using errcode = '22023';
    end if;

    v_resto := v_cantidad;
    for v_lote in select id, lote, cantidad from stock_vehiculo_lotes
                   where stock_vehiculo_id = v_sv.id and cantidad > 0
                   order by fecha_caducidad nulls last, created_at
                   for update loop
      exit when v_resto = 0;
      v_toma := least(v_resto, v_lote.cantidad);
      select cantidad_actual into v_anterior from stock_vehiculo where id = v_sv.id;
      perform fn_svl_restar(v_lote.id, v_toma);
      select cantidad_actual into v_nueva from stock_vehiculo where id = v_sv.id;
      insert into movimientos_stock (stock_vehiculo_id, vehiculo_id, producto_id, tipo, cantidad, cantidad_anterior,
                                     cantidad_nueva, motivo, referencia, lote, usuario_id, id_servicio, observaciones)
      values (v_sv.id, v_sv.vehiculo_id, v_sv.producto_id, 'salida', v_toma, v_anterior, v_nueva, v_motivo,
              'traslado', v_lote.lote, auth.uid(), p_traslado_id, nullif(btrim(p_observaciones), ''));
      v_resto := v_resto - v_toma;
    end loop;

    -- Lo que no estaba registrado en el vehículo también deja rastro (sin lote) para el informe de consumo
    if v_resto > 0 then
      insert into movimientos_stock (stock_vehiculo_id, vehiculo_id, producto_id, tipo, cantidad, cantidad_anterior,
                                     cantidad_nueva, motivo, referencia, usuario_id, id_servicio, observaciones)
      values (v_sv.id, v_sv.vehiculo_id, v_sv.producto_id, 'salida', v_resto, 0, 0,
              v_motivo || ' (sin stock registrado)', 'traslado', auth.uid(), p_traslado_id,
              nullif(btrim(p_observaciones), ''));
    end if;

    v_consumos := v_consumos || jsonb_build_object('producto', v_nombre, 'cantidad', v_cantidad,
                                                   'sin_stock', v_resto);
    v_pedido := v_pedido || jsonb_build_object('producto_id', v_sv.producto_id, 'cantidad', v_cantidad,
                                               'causa', 'consumo');
  end loop;

  if p_pedir_reposicion then
    v_resultado := fn_solicitar_reposicion_pedido(v_tr.id_vehiculo, v_pedido, v_motivo);
  end if;

  return json_build_object('consumos', v_consumos, 'pedido', v_resultado);
end;
$$;

-- Material consumido en un traslado (agregado por producto)
create or replace function public.fn_consumo_material_traslado(p_traslado_id uuid)
returns table (producto_id uuid, producto_nombre text, cantidad integer, ultimo timestamptz)
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  perform fn_exigir_misma_empresa('traslados', p_traslado_id);
  return query
    select m.producto_id, upper(p.nombre)::text, sum(m.cantidad)::integer, max(m.created_at)
      from movimientos_stock m
      join productos p on p.id = m.producto_id
     where m.id_servicio = p_traslado_id and m.tipo = 'salida' and m.empresa_id = fn_mi_empresa_id()
     group by m.producto_id, p.nombre
     order by upper(p.nombre);
end;
$$;

-- ─── D6 · Checklist ↔ producto ───────────────────────────────────────────────────────────────────────────────
create or replace function public.fn_enlazar_item_checklist(p_item_id uuid, p_producto_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if coalesce(fn_rol_en(array['admin']), false) = false then
    raise exception 'Permiso denegado: solo administración' using errcode = '42501';
  end if;
  perform fn_exigir_misma_empresa('plantilla_checklist_vehiculo', p_item_id);
  if p_producto_id is not null then
    if not exists (select 1 from productos where id = p_producto_id and activo) then
      raise exception 'Producto no válido' using errcode = '22023';
    end if;
  end if;
  update plantilla_checklist_vehiculo set producto_id = p_producto_id where id = p_item_id;
  if not found then
    raise exception 'Ítem no encontrado' using errcode = 'P0002';
  end if;
end;
$$;

revoke all on function public.fn_recepcionar_compra(uuid, text, date, jsonb, text, uuid) from public, anon;
revoke all on function public.fn_consumir_material_servicio(uuid, jsonb, boolean, text) from public, anon;
revoke all on function public.fn_consumo_material_traslado(uuid) from public, anon;
revoke all on function public.fn_enlazar_item_checklist(uuid, uuid) from public, anon;
grant execute on function public.fn_recepcionar_compra(uuid, text, date, jsonb, text, uuid) to authenticated;
grant execute on function public.fn_consumir_material_servicio(uuid, jsonb, boolean, text) to authenticated;
grant execute on function public.fn_consumo_material_traslado(uuid) to authenticated;
grant execute on function public.fn_enlazar_item_checklist(uuid, uuid) to authenticated;
