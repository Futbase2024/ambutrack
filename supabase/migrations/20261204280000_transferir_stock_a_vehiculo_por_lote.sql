-- Material y caducidades · Fase 1 · T1
-- Plan: docs/plans/material_caducidades_fase1.md
--
-- transferir_stock_a_vehiculo:
--   * Lote y caducidad se toman de la fila origen de `stock` (los parámetros p_lote y
--     p_fecha_caducidad se mantienen solo por compatibilidad con clientes ya desplegados y se ignoran).
--   * Destino por lote: suma al mismo lote; si no existe, adopta la fila de plantilla vacía
--     (sin lote ni caducidad); si no, crea una línea manual con su lote y caducidad.
--   * El movimiento se registra como 'transferencia' y con vehiculo_id, para que salga en el
--     historial del vehículo.
-- Corrección de datos: los traspasos históricos guardados como 'salida' pasan a 'transferencia'.

CREATE OR REPLACE FUNCTION public.transferir_stock_a_vehiculo(
  p_stock_id uuid,
  p_vehiculo_id uuid,
  p_cantidad numeric,
  p_motivo text,
  p_lote text DEFAULT NULL,                          -- obsoleto: se ignora
  p_fecha_caducidad timestamp without time zone DEFAULT NULL  -- obsoleto: se ignora
)
RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_origen    public.stock%ROWTYPE;
  v_destino   public.stock_vehiculo%ROWTYPE;
  v_cantidad  integer;
  v_accion    text;
  v_anterior  integer;
BEGIN
  PERFORM public.fn_exigir_misma_empresa('stock', p_stock_id);
  PERFORM public.fn_exigir_misma_empresa('tvehiculos', p_vehiculo_id);

  IF coalesce(public.fn_rol_actual() IN ('admin', 'jefe_mantenimiento', 'tecnico'), false) = false THEN
    RAISE EXCEPTION 'Permiso denegado: solo personal de almacén puede transferir stock'
      USING ERRCODE = '42501';
  END IF;

  IF p_cantidad IS NULL OR p_cantidad <= 0 OR p_cantidad <> trunc(p_cantidad) THEN
    RAISE EXCEPTION 'Cantidad no válida: %', p_cantidad USING ERRCODE = '22023';
  END IF;
  v_cantidad := p_cantidad::integer;

  IF NOT EXISTS (SELECT 1 FROM public.tvehiculos WHERE id = p_vehiculo_id) THEN
    RAISE EXCEPTION 'Vehículo no encontrado: %', p_vehiculo_id USING ERRCODE = 'P0002';
  END IF;

  SELECT * INTO v_origen
    FROM public.stock
   WHERE id = p_stock_id AND activo = true
   FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Stock no encontrado o inactivo: %', p_stock_id USING ERRCODE = 'P0002';
  END IF;

  IF v_origen.cantidad_actual < v_cantidad THEN
    RAISE EXCEPTION 'Stock insuficiente. Disponible: %, Solicitado: %', v_origen.cantidad_actual, v_cantidad
      USING ERRCODE = '22023';
  END IF;

  -- 1) Mismo lote en el vehículo (sin lote: misma caducidad)
  SELECT * INTO v_destino
    FROM public.stock_vehiculo
   WHERE vehiculo_id = p_vehiculo_id
     AND producto_id = v_origen.id_producto
     AND (
           (v_origen.lote IS NOT NULL AND lote = v_origen.lote)
        OR (v_origen.lote IS NULL AND lote IS NULL
            AND fecha_caducidad IS NOT DISTINCT FROM v_origen.fecha_caducidad)
         )
   ORDER BY excluido, (plantilla_item_id IS NULL), id
   LIMIT 1
   FOR UPDATE;

  IF FOUND THEN
    v_accion := 'sumado';
  ELSE
    -- 2) Fila de plantilla todavía sin lote ni caducidad: se adopta
    SELECT * INTO v_destino
      FROM public.stock_vehiculo
     WHERE vehiculo_id = p_vehiculo_id
       AND producto_id = v_origen.id_producto
       AND plantilla_item_id IS NOT NULL
       AND NOT excluido
       AND lote IS NULL
       AND fecha_caducidad IS NULL
     ORDER BY id
     LIMIT 1
     FOR UPDATE;

    IF FOUND THEN
      v_accion := 'adoptado';
    END IF;
  END IF;

  IF v_accion IS NULL THEN
    -- 3) Línea manual nueva con su lote y caducidad
    v_anterior := 0;
    INSERT INTO public.stock_vehiculo (
      vehiculo_id, producto_id, cantidad_actual, lote, fecha_caducidad, origen, updated_at, updated_by
    ) VALUES (
      p_vehiculo_id, v_origen.id_producto, v_cantidad, v_origen.lote, v_origen.fecha_caducidad,
      'manual', now(), auth.uid()
    )
    RETURNING * INTO v_destino;
    v_accion := 'creado';
  ELSE
    v_anterior := v_destino.cantidad_actual;
    UPDATE public.stock_vehiculo
       SET cantidad_actual = cantidad_actual + v_cantidad,
           lote            = COALESCE(lote, v_origen.lote),
           fecha_caducidad = COALESCE(fecha_caducidad, v_origen.fecha_caducidad),
           updated_at      = now(),
           updated_by      = COALESCE(auth.uid(), updated_by)
     WHERE id = v_destino.id
     RETURNING * INTO v_destino;
  END IF;

  UPDATE public.stock
     SET cantidad_actual = cantidad_actual - v_cantidad,
         updated_at      = now()
   WHERE id = p_stock_id;

  INSERT INTO public.movimientos_stock (
    stock_vehiculo_id, vehiculo_id, vehiculo_destino_id, id_almacen_origen, producto_id,
    tipo, cantidad, cantidad_anterior, cantidad_nueva, motivo, lote, usuario_id, created_at
  ) VALUES (
    v_destino.id, p_vehiculo_id, p_vehiculo_id, v_origen.id_almacen, v_origen.id_producto,
    'transferencia', v_cantidad, v_anterior, v_destino.cantidad_actual, p_motivo, v_origen.lote,
    auth.uid(), now()
  );

  RETURN json_build_object(
    'success', true,
    'accion', v_accion,
    'stock_id', p_stock_id,
    'vehiculo_id', p_vehiculo_id,
    'stock_vehiculo_id', v_destino.id,
    'cantidad_transferida', v_cantidad,
    'lote', v_origen.lote,
    'fecha_caducidad', v_origen.fecha_caducidad,
    'stock_almacen_restante', v_origen.cantidad_actual - v_cantidad
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.transferir_stock_a_vehiculo(uuid, uuid, numeric, text, text, timestamp without time zone)
  FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.transferir_stock_a_vehiculo(uuid, uuid, numeric, text, text, timestamp without time zone)
  TO authenticated, service_role;

-- Corrección de datos: traspasos históricos registrados como 'salida'
UPDATE public.movimientos_stock
   SET tipo = 'transferencia',
       vehiculo_id = vehiculo_destino_id
 WHERE tipo = 'salida'
   AND vehiculo_destino_id IS NOT NULL
   AND vehiculo_id IS NULL;
