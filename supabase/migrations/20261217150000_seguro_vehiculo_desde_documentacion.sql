-- Fecha del seguro del vehículo = la de su póliza en Documentación.
--  1. Trigger: al guardar/borrar un documento de seguro (categoría 'seguro') se copia
--     a tvehiculos.fecha_vencimiento_seguro el vencimiento más reciente de sus pólizas.
--     Si el vehículo se queda sin pólizas, su fecha no se toca.
--  2. Vista de alertas: la alerta de seguro "del vehículo" solo sale si no tiene póliza
--     en Documentación (si la tiene, avisa la del documento y no se duplica).

CREATE OR REPLACE FUNCTION public.fn_sincronizar_seguro_vehiculo(p_vehiculo_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_fecha date;
BEGIN
  SELECT max(dv.fecha_vencimiento) INTO v_fecha
    FROM ambutrack_documentacion_vehiculos dv
    JOIN ambutrack_tipos_documento_vehiculo tdv ON tdv.id = dv.tipo_documento_id
   WHERE dv.vehiculo_id = p_vehiculo_id
     AND tdv.categoria = 'seguro'
     AND dv.fecha_vencimiento IS NOT NULL
     AND dv.estado IN ('vigente', 'proxima_vencer', 'vencida');

  IF v_fecha IS NOT NULL THEN
    UPDATE tvehiculos
       SET fecha_vencimiento_seguro = v_fecha
     WHERE id = p_vehiculo_id
       AND fecha_vencimiento_seguro IS DISTINCT FROM v_fecha;
  END IF;
END;
$$;

REVOKE ALL ON FUNCTION public.fn_sincronizar_seguro_vehiculo(uuid) FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION public.trg_documentacion_sincronizar_seguro()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF TG_OP IN ('UPDATE', 'DELETE') THEN
    PERFORM fn_sincronizar_seguro_vehiculo(OLD.vehiculo_id);
  END IF;
  IF TG_OP IN ('INSERT', 'UPDATE') AND (TG_OP = 'INSERT' OR NEW.vehiculo_id IS DISTINCT FROM OLD.vehiculo_id) THEN
    PERFORM fn_sincronizar_seguro_vehiculo(NEW.vehiculo_id);
  END IF;
  RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS trg_documentacion_sincronizar_seguro ON public.ambutrack_documentacion_vehiculos;
CREATE TRIGGER trg_documentacion_sincronizar_seguro
  AFTER INSERT OR UPDATE OR DELETE ON public.ambutrack_documentacion_vehiculos
  FOR EACH ROW EXECUTE FUNCTION public.trg_documentacion_sincronizar_seguro();

-- Pólizas ya existentes
SELECT public.fn_sincronizar_seguro_vehiculo(dv.vehiculo_id)
  FROM (SELECT DISTINCT vehiculo_id FROM ambutrack_documentacion_vehiculos) dv;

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
     AND NOT EXISTS (
       SELECT 1
         FROM ambutrack_documentacion_vehiculos dv
         JOIN ambutrack_tipos_documento_vehiculo tdv ON tdv.id = dv.tipo_documento_id
        WHERE dv.vehiculo_id = v.id AND tdv.categoria = 'seguro'::text AND dv.fecha_vencimiento IS NOT NULL
          AND dv.estado = ANY (ARRAY['vigente'::text, 'proxima_vencer'::text, 'vencida'::text]))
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
   WHERE tr.fecha_vencimiento IS NOT NULL AND (tr.estado = ANY (ARRAY['pendiente'::text, 'vencida'::text]))
     AND v.activo = true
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
           CASE
             WHEN eq.items = 1 THEN eq.primer_item::text
             ELSE ((eq.items || ' items ('::text) || eq.primer_item::text) || '...)'::text
           END,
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
           CASE
             WHEN ma.items = 1 THEN ma.primer_item::text
             ELSE ((ma.items || ' lotes ('::text) || ma.primer_item::text) || '...)'::text
           END,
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
       CASE
         WHEN dias_restantes < 7 THEN 'critica'::text
         WHEN dias_restantes < 30 THEN 'alta'::text
         WHEN dias_restantes < 60 THEN 'media'::text
         ELSE 'baja'::text
       END AS severidad,
       dias_restantes < 7 AS es_critica,
       CASE
         WHEN dias_restantes < 0 THEN 1
         WHEN dias_restantes < 7 THEN 2
         WHEN dias_restantes < 30 THEN 3
         WHEN dias_restantes < 60 THEN 4
         ELSE 5
       END AS prioridad
  FROM base b
 WHERE dias_restantes <= umbral;
