-- Alertas de caducidad (fin de vida útil) del vehículo: tvehiculos.fecha_caducidad.
-- Avisa desde 180 días antes e incluye los ya caducados mientras el vehículo no esté de baja.

CREATE OR REPLACE VIEW public.vw_alertas_caducidad_activas
WITH (security_invoker = on) AS
WITH base AS (
  SELECT 'itv'::text AS tipo_alerta, v.id AS entidad_id, 'VEHICULO:'::text || v.id AS entidad_key,
         (((v.matricula || ' - '::text) || v.marca) || ' '::text) || v.modelo AS entidad_nombre,
         COALESCE(v.proxima_itv, '2099-12-31'::date) AS fecha_caducidad,
         COALESCE(v.proxima_itv - CURRENT_DATE, 0) AS dias_restantes,
         'vehiculos'::text AS tabla_origen, 60 AS umbral
    FROM tvehiculos v
   WHERE v.proxima_itv IS NOT NULL AND v.activo = true AND v.proxima_itv > CURRENT_DATE
  UNION ALL
  SELECT 'seguro'::text, v.id, 'VEHICULO:'::text || v.id,
         (((v.matricula || ' - '::text) || v.marca) || ' '::text) || v.modelo,
         COALESCE(v.fecha_vencimiento_seguro, '2099-12-31'::date),
         COALESCE(v.fecha_vencimiento_seguro - CURRENT_DATE, 0), 'vehiculos'::text, 30
    FROM tvehiculos v
   WHERE v.fecha_vencimiento_seguro IS NOT NULL AND v.activo = true AND v.fecha_vencimiento_seguro > CURRENT_DATE
  UNION ALL
  SELECT 'homologacion'::text, v.id, 'VEHICULO:'::text || v.id,
         (((v.matricula || ' - '::text) || v.marca) || ' '::text) || v.modelo,
         COALESCE(v.fecha_vencimiento_homologacion, '2099-12-31'::date),
         COALESCE(v.fecha_vencimiento_homologacion - CURRENT_DATE, 0), 'vehiculos'::text, 90
    FROM tvehiculos v
   WHERE v.fecha_vencimiento_homologacion IS NOT NULL AND v.activo = true AND v.fecha_vencimiento_homologacion > CURRENT_DATE
  UNION ALL
  SELECT 'caducidad_vehiculo'::text, v.id, 'CADUCIDAD_VEHICULO:'::text || v.id,
         (((v.matricula || ' - '::text) || v.marca) || ' '::text) || v.modelo,
         v.fecha_caducidad, v.fecha_caducidad - CURRENT_DATE, 'vehiculos'::text, 180
    FROM tvehiculos v
   WHERE v.fecha_caducidad IS NOT NULL AND v.activo = true AND v.estado <> 'baja'::text
  UNION ALL
  SELECT CASE
           WHEN tdv.categoria = 'seguro'::text THEN 'seguro'::text
           WHEN tdv.codigo = ANY (ARRAY['itv'::text, 'homologacion_sanitaria'::text]) THEN tdv.codigo
           ELSE 'documentacion'::text
         END,
         dv.id, 'DOCUMENTO:'::text || dv.id, (v.matricula || ' - '::text) || tdv.nombre,
         COALESCE(dv.fecha_vencimiento, '2099-12-31'::date),
         COALESCE(dv.fecha_vencimiento - CURRENT_DATE, 0), 'documentacion_vehiculos'::text, 30
    FROM ambutrack_documentacion_vehiculos dv
    JOIN tvehiculos v ON dv.vehiculo_id = v.id
    JOIN ambutrack_tipos_documento_vehiculo tdv ON dv.tipo_documento_id = tdv.id
   WHERE dv.fecha_vencimiento IS NOT NULL
     AND (dv.estado = ANY (ARRAY['vigente'::text, 'proxima_vencer'::text, 'vencida'::text])) AND v.activo = true
  UNION ALL
  SELECT CASE tr.tipo
           WHEN 'itv'::text THEN 'itv'::text
           WHEN 'revision_tecnica'::text THEN 'revision_tecnica'::text
           WHEN 'homologacion'::text THEN 'homologacion'::text
           ELSE 'revision'::text
         END,
         tr.id, 'ITV_REVISION:'::text || tr.id, (v.matricula || ' - '::text) || tr.tipo,
         COALESCE(tr.fecha_vencimiento, '2099-12-31'::date::timestamp with time zone),
         COALESCE(tr.fecha_vencimiento::date - CURRENT_DATE, 0), 'titv_revisiones'::text, 60
    FROM titv_revisiones tr
    JOIN tvehiculos v ON tr.vehiculo_id = v.id
   WHERE tr.fecha_vencimiento IS NOT NULL AND (tr.estado = ANY (ARRAY['pendiente'::text, 'vencida'::text])) AND v.activo = true
  UNION ALL
  SELECT 'mantenimiento'::text, m.id, 'MANTENIMIENTO:'::text || m.id, 'Mantenimiento: '::text || v.matricula,
         COALESCE(m.fecha_programada, '2099-12-31'::date),
         COALESCE(m.fecha_programada - CURRENT_DATE, 0), 'mantenimientos'::text, 7
    FROM tmantenimientos m
    JOIN tvehiculos v ON m.vehiculo_id = v.id
   WHERE m.fecha_programada IS NOT NULL AND m.fecha_programada >= CURRENT_DATE
     AND m.estado <> 'completado'::text AND v.activo = true
  UNION ALL
  SELECT 'equipamiento'::text, eq.vehiculo_id, 'EQUIPAMIENTO:'::text || eq.vehiculo_id,
         (eq.matricula || ' - Equipamiento: '::text) ||
           CASE WHEN eq.items = 1 THEN eq.primer_item::text
                ELSE ((eq.items || ' items ('::text) || eq.primer_item::text) || '...)'::text END,
         eq.fecha_caducidad::timestamp with time zone, eq.dias_restantes, 'stock_vehiculo'::text, 30
    FROM (SELECT sv.vehiculo_id, v.matricula, count(*)::integer AS items,
                 min(sv.fecha_caducidad) AS fecha_caducidad,
                 min(sv.fecha_caducidad) - CURRENT_DATE AS dias_restantes,
                 (array_agg(p.nombre ORDER BY sv.fecha_caducidad, p.nombre))[1] AS primer_item
            FROM stock_vehiculo sv
            JOIN tvehiculos v ON v.id = sv.vehiculo_id
            JOIN productos p ON p.id = sv.producto_id
            LEFT JOIN plantilla_equipamiento_items pi ON pi.id = sv.plantilla_item_id
            LEFT JOIN plantillas_equipamiento pl ON pl.id = pi.plantilla_id
           WHERE sv.fecha_caducidad IS NOT NULL AND sv.fecha_caducidad <= (CURRENT_DATE + 30) AND NOT sv.excluido
             AND v.activo = true AND (sv.origen = 'manual'::text OR pi.activo AND pl.activo)
           GROUP BY sv.vehiculo_id, v.matricula) eq
  UNION ALL
  SELECT 'material_almacen'::text, ma.almacen_id, 'ALMACEN:'::text || ma.almacen_id,
         (ma.almacen_nombre::text || ' - Material: '::text) ||
           CASE WHEN ma.items = 1 THEN ma.primer_item::text
                ELSE ((ma.items || ' lotes ('::text) || ma.primer_item::text) || '...)'::text END,
         ma.fecha_caducidad::timestamp with time zone, ma.dias_restantes, 'stock'::text, 30
    FROM (SELECT a.id AS almacen_id, a.nombre AS almacen_nombre, count(*)::integer AS items,
                 min(s.fecha_caducidad) AS fecha_caducidad,
                 min(s.fecha_caducidad) - CURRENT_DATE AS dias_restantes,
                 (array_agg(p.nombre ORDER BY s.fecha_caducidad, p.nombre))[1] AS primer_item
            FROM stock s
            JOIN almacenes a ON a.id = s.id_almacen
            JOIN productos p ON p.id = s.id_producto
           WHERE s.activo = true AND s.cantidad_actual > 0::numeric AND s.fecha_caducidad IS NOT NULL
             AND s.fecha_caducidad <= (CURRENT_DATE + 30) AND COALESCE(a.activo, true)
           GROUP BY a.id, a.nombre) ma
)
SELECT tipo_alerta, entidad_id, entidad_key, entidad_nombre, fecha_caducidad, dias_restantes, tabla_origen,
       CASE WHEN dias_restantes < 7 THEN 'critica'::text
            WHEN dias_restantes < 30 THEN 'alta'::text
            WHEN dias_restantes < 60 THEN 'media'::text
            ELSE 'baja'::text END AS severidad,
       dias_restantes < 7 AS es_critica,
       CASE WHEN dias_restantes < 0 THEN 1
            WHEN dias_restantes < 7 THEN 2
            WHEN dias_restantes < 30 THEN 3
            WHEN dias_restantes < 60 THEN 4
            ELSE 5 END AS prioridad
  FROM base b
 WHERE dias_restantes <= umbral;

CREATE OR REPLACE FUNCTION public.obtener_alertas_activas(p_usuario_id uuid DEFAULT NULL::uuid, p_umbral_seguro integer DEFAULT 90, p_umbral_itv integer DEFAULT 90, p_umbral_homologacion integer DEFAULT 90, p_umbral_mantenimiento integer DEFAULT 90, p_incluir_vistas boolean DEFAULT true)
 RETURNS TABLE(tipo_alerta text, entidad_id text, entidad_key text, entidad_nombre text, fecha_caducidad date, dias_restantes integer, severidad text, tabla_origen text, es_critica boolean, prioridad integer)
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
           (v.tipo_alerta = 'material_almacen' AND v.dias_restantes <= 30) OR
           (v.tipo_alerta = 'caducidad_vehiculo' AND v.dias_restantes <= 180)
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

-- Permitir marcar como vista la nueva alerta
ALTER TABLE public.ambutrack_alertas_caducidad_vistas
  DROP CONSTRAINT IF EXISTS ambutrack_alertas_caducidad_vistas_tipo_alerta_check;
ALTER TABLE public.ambutrack_alertas_caducidad_vistas
  ADD CONSTRAINT ambutrack_alertas_caducidad_vistas_tipo_alerta_check CHECK (tipo_alerta = ANY (ARRAY[
    'seguro', 'itv', 'homologacion', 'mantenimiento', 'revision', 'revision_tecnica', 'equipamiento',
    'documentacion', 'material_almacen', 'caducidad_vehiculo'
  ]::text[]));
