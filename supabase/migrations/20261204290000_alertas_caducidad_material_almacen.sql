-- Material y caducidades · Fase 1 · T4
-- Plan: docs/plans/material_caducidades_fase1.md
--
-- vw_alertas_caducidad_activas:
--   * Se compacta: cada origen aporta (tipo, entidad, fecha, días, umbral) y la severidad,
--     criticidad y prioridad se calculan una sola vez. Mismo resultado que la versión anterior.
--   * Nuevo origen 'material_almacen': lotes del almacén (tabla stock) con caducidad <= 30 días
--     (incluidos los ya caducados), agrupados por almacén como 'equipamiento' lo hace por vehículo.
-- obtener_alertas_activas: incluye 'material_almacen' (<= 30 días).

CREATE OR REPLACE VIEW public.vw_alertas_caducidad_activas
WITH (security_invoker = on) AS
WITH base AS (
  -- ITV del vehículo
  SELECT 'itv'::text AS tipo_alerta,
         v.id AS entidad_id,
         'VEHICULO:'::text || v.id AS entidad_key,
         v.matricula || ' - ' || v.marca || ' ' || v.modelo AS entidad_nombre,
         COALESCE(v.proxima_itv, '2099-12-31'::date) AS fecha_caducidad,
         COALESCE(v.proxima_itv - CURRENT_DATE, 0) AS dias_restantes,
         'vehiculos'::text AS tabla_origen,
         60 AS umbral
    FROM public.tvehiculos v
   WHERE v.proxima_itv IS NOT NULL AND v.activo = true AND v.proxima_itv > CURRENT_DATE

  UNION ALL
  -- Seguro del vehículo
  SELECT 'seguro', v.id, 'VEHICULO:'::text || v.id,
         v.matricula || ' - ' || v.marca || ' ' || v.modelo,
         COALESCE(v.fecha_vencimiento_seguro, '2099-12-31'::date),
         COALESCE(v.fecha_vencimiento_seguro - CURRENT_DATE, 0),
         'vehiculos', 30
    FROM public.tvehiculos v
   WHERE v.fecha_vencimiento_seguro IS NOT NULL AND v.activo = true
     AND v.fecha_vencimiento_seguro > CURRENT_DATE

  UNION ALL
  -- Homologación sanitaria del vehículo
  SELECT 'homologacion', v.id, 'VEHICULO:'::text || v.id,
         v.matricula || ' - ' || v.marca || ' ' || v.modelo,
         COALESCE(v.fecha_vencimiento_homologacion, '2099-12-31'::date),
         COALESCE(v.fecha_vencimiento_homologacion - CURRENT_DATE, 0),
         'vehiculos', 90
    FROM public.tvehiculos v
   WHERE v.fecha_vencimiento_homologacion IS NOT NULL AND v.activo = true
     AND v.fecha_vencimiento_homologacion > CURRENT_DATE

  UNION ALL
  -- Documentación del vehículo
  SELECT CASE
           WHEN tdv.categoria = 'seguro' THEN 'seguro'
           WHEN tdv.codigo = ANY (ARRAY['itv', 'homologacion_sanitaria']) THEN tdv.codigo
           ELSE 'documentacion'
         END,
         dv.id, 'DOCUMENTO:'::text || dv.id,
         v.matricula || ' - ' || tdv.nombre,
         COALESCE(dv.fecha_vencimiento, '2099-12-31'::date),
         COALESCE(dv.fecha_vencimiento - CURRENT_DATE, 0),
         'documentacion_vehiculos', 30
    FROM public.ambutrack_documentacion_vehiculos dv
    JOIN public.tvehiculos v ON dv.vehiculo_id = v.id
    JOIN public.ambutrack_tipos_documento_vehiculo tdv ON dv.tipo_documento_id = tdv.id
   WHERE dv.fecha_vencimiento IS NOT NULL
     AND dv.estado = ANY (ARRAY['vigente', 'proxima_vencer', 'vencida'])
     AND v.activo = true

  UNION ALL
  -- ITV / revisiones programadas
  SELECT CASE tr.tipo
           WHEN 'itv' THEN 'itv'
           WHEN 'revision_tecnica' THEN 'revision_tecnica'
           WHEN 'homologacion' THEN 'homologacion'
           ELSE 'revision'
         END,
         tr.id, 'ITV_REVISION:'::text || tr.id,
         v.matricula || ' - ' || tr.tipo,
         COALESCE(tr.fecha_vencimiento, '2099-12-31'::date::timestamptz),
         COALESCE(tr.fecha_vencimiento::date - CURRENT_DATE, 0),
         'titv_revisiones', 60
    FROM public.titv_revisiones tr
    JOIN public.tvehiculos v ON tr.vehiculo_id = v.id
   WHERE tr.fecha_vencimiento IS NOT NULL
     AND tr.estado = ANY (ARRAY['pendiente', 'vencida'])
     AND v.activo = true

  UNION ALL
  -- Mantenimientos programados
  SELECT 'mantenimiento', m.id, 'MANTENIMIENTO:'::text || m.id,
         'Mantenimiento: ' || v.matricula,
         COALESCE(m.fecha_programada, '2099-12-31'::date),
         COALESCE(m.fecha_programada - CURRENT_DATE, 0),
         'mantenimientos', 7
    FROM public.tmantenimientos m
    JOIN public.tvehiculos v ON m.vehiculo_id = v.id
   WHERE m.fecha_programada IS NOT NULL AND m.fecha_programada >= CURRENT_DATE
     AND m.estado <> 'completado' AND v.activo = true

  UNION ALL
  -- Equipamiento del vehículo (agrupado por vehículo)
  SELECT 'equipamiento', eq.vehiculo_id, 'EQUIPAMIENTO:'::text || eq.vehiculo_id,
         eq.matricula || ' - Equipamiento: ' ||
           CASE WHEN eq.items = 1 THEN eq.primer_item::text
                ELSE eq.items || ' items (' || eq.primer_item::text || '...)' END,
         eq.fecha_caducidad::timestamptz,
         eq.dias_restantes,
         'stock_vehiculo', 30
    FROM (
      SELECT sv.vehiculo_id, v.matricula,
             count(*)::integer AS items,
             min(sv.fecha_caducidad) AS fecha_caducidad,
             min(sv.fecha_caducidad) - CURRENT_DATE AS dias_restantes,
             (array_agg(p.nombre ORDER BY sv.fecha_caducidad, p.nombre))[1] AS primer_item
        FROM public.stock_vehiculo sv
        JOIN public.tvehiculos v ON v.id = sv.vehiculo_id
        JOIN public.productos p ON p.id = sv.producto_id
        LEFT JOIN public.plantilla_equipamiento_items pi ON pi.id = sv.plantilla_item_id
        LEFT JOIN public.plantillas_equipamiento pl ON pl.id = pi.plantilla_id
       WHERE sv.fecha_caducidad IS NOT NULL
         AND sv.fecha_caducidad <= CURRENT_DATE + 30
         AND NOT sv.excluido
         AND v.activo = true
         AND (sv.origen = 'manual' OR (pi.activo AND pl.activo))
       GROUP BY sv.vehiculo_id, v.matricula
    ) eq

  UNION ALL
  -- Material del almacén (agrupado por almacén)
  SELECT 'material_almacen', ma.almacen_id, 'ALMACEN:'::text || ma.almacen_id,
         ma.almacen_nombre || ' - Material: ' ||
           CASE WHEN ma.items = 1 THEN ma.primer_item::text
                ELSE ma.items || ' lotes (' || ma.primer_item::text || '...)' END,
         ma.fecha_caducidad::timestamptz,
         ma.dias_restantes,
         'stock', 30
    FROM (
      SELECT a.id AS almacen_id, a.nombre AS almacen_nombre,
             count(*)::integer AS items,
             min(s.fecha_caducidad) AS fecha_caducidad,
             min(s.fecha_caducidad) - CURRENT_DATE AS dias_restantes,
             (array_agg(p.nombre ORDER BY s.fecha_caducidad, p.nombre))[1] AS primer_item
        FROM public.stock s
        JOIN public.almacenes a ON a.id = s.id_almacen
        JOIN public.productos p ON p.id = s.id_producto
       WHERE s.activo = true
         AND s.cantidad_actual > 0
         AND s.fecha_caducidad IS NOT NULL
         AND s.fecha_caducidad <= CURRENT_DATE + 30
         AND COALESCE(a.activo, true)
       GROUP BY a.id, a.nombre
    ) ma
)
SELECT b.tipo_alerta,
       b.entidad_id,
       b.entidad_key,
       b.entidad_nombre,
       b.fecha_caducidad,
       b.dias_restantes,
       b.tabla_origen,
       CASE
         WHEN b.dias_restantes < 7 THEN 'critica'
         WHEN b.dias_restantes < 30 THEN 'alta'
         WHEN b.dias_restantes < 60 THEN 'media'
         ELSE 'baja'
       END AS severidad,
       (b.dias_restantes < 7) AS es_critica,
       CASE
         WHEN b.dias_restantes < 0 THEN 1
         WHEN b.dias_restantes < 7 THEN 2
         WHEN b.dias_restantes < 30 THEN 3
         WHEN b.dias_restantes < 60 THEN 4
         ELSE 5
       END AS prioridad
  FROM base b
 WHERE b.dias_restantes <= b.umbral;

CREATE OR REPLACE FUNCTION public.obtener_alertas_activas(
  p_usuario_id uuid DEFAULT NULL::uuid,
  p_umbral_seguro integer DEFAULT 90,
  p_umbral_itv integer DEFAULT 90,
  p_umbral_homologacion integer DEFAULT 90,
  p_umbral_mantenimiento integer DEFAULT 90,
  p_incluir_vistas boolean DEFAULT true
)
RETURNS TABLE(tipo_alerta text, entidad_id text, entidad_key text, entidad_nombre text, fecha_caducidad date,
              dias_restantes integer, severidad text, tabla_origen text, es_critica boolean, prioridad integer)
LANGUAGE plpgsql
SET search_path TO 'public'
AS $function$
BEGIN
  IF p_usuario_id IS NOT NULL THEN
    PERFORM public.fn_exigir_mismo_usuario(p_usuario_id);
  END IF;

  RETURN QUERY
  SELECT v.tipo_alerta::TEXT, v.entidad_id::TEXT, v.entidad_key::TEXT, v.entidad_nombre::TEXT,
         v.fecha_caducidad::DATE, v.dias_restantes::INTEGER, v.severidad::TEXT, v.tabla_origen::TEXT,
         v.es_critica::BOOLEAN, v.prioridad::INTEGER
    FROM public.vw_alertas_caducidad_activas v
   WHERE (
           (v.tipo_alerta = 'seguro' AND v.dias_restantes <= p_umbral_seguro) OR
           (v.tipo_alerta = 'itv' AND v.dias_restantes <= p_umbral_itv) OR
           (v.tipo_alerta = 'homologacion' AND v.dias_restantes <= p_umbral_homologacion) OR
           (v.tipo_alerta = 'revision_tecnica' AND v.dias_restantes <= p_umbral_itv) OR
           (v.tipo_alerta = 'revision' AND v.dias_restantes <= p_umbral_itv) OR
           (v.tipo_alerta = 'mantenimiento' AND v.dias_restantes <= p_umbral_mantenimiento) OR
           (v.tipo_alerta = 'equipamiento' AND v.dias_restantes <= 30) OR
           (v.tipo_alerta = 'material_almacen' AND v.dias_restantes <= 30)
         )
     AND (
           p_incluir_vistas = true
           OR p_usuario_id IS NULL
           OR NOT EXISTS (
             SELECT 1 FROM public.ambutrack_alertas_caducidad_vistas av
              WHERE av.usuario_id = p_usuario_id
                AND av.tipo_alerta = v.tipo_alerta
                AND av.entidad_id = v.entidad_id
                AND av.fecha_visualizacion = CURRENT_DATE
           )
         )
   ORDER BY v.prioridad ASC, v.dias_restantes ASC;
END;
$function$;

-- Las alertas vistas deben admitir todos los tipos que devuelve la vista
-- ('documentacion' ya fallaba al marcarse como vista; 'material_almacen' es nuevo).
ALTER TABLE public.ambutrack_alertas_caducidad_vistas
  DROP CONSTRAINT ambutrack_alertas_caducidad_vistas_tipo_alerta_check;
ALTER TABLE public.ambutrack_alertas_caducidad_vistas
  ADD CONSTRAINT ambutrack_alertas_caducidad_vistas_tipo_alerta_check
  CHECK (tipo_alerta = ANY (ARRAY['seguro', 'itv', 'homologacion', 'mantenimiento', 'revision', 'revision_tecnica',
                                  'equipamiento', 'documentacion', 'material_almacen']));
