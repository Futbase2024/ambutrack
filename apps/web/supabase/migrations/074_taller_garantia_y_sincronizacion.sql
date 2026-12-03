-- =============================================
-- TALLER (auditoría 2026-12, punto 3.4 / plan taller fase 4)
--
-- 1. fecha_fin_garantia se calcula en la BD:
--      fecha_finalizacion (o fecha_cierre) + garantia_meses
--    Si no hay meses de garantía o la orden no ha terminado, se respeta el
--    valor que venga (permite fijarla a mano).
--
-- 2. Al FINALIZAR o CERRAR una orden (o si cambia su coste estando terminada):
--    - Avería de origen (incidencia_id): recibe el coste total de la orden en
--      costo_reparacion; taller_responsable y solucion_aplicada se rellenan
--      solo si estaban vacíos. No se cambia el estado de la avería (eso sigue
--      siendo decisión del gestor y dispara su propio aviso).
--    - El informe de costes ya ignora el coste de una avería con orden, así
--      que no se cuenta dos veces.
--
-- 3. Mantenimiento de origen (mantenimiento_id): al crear o actualizar la
--    orden se enlaza su numero_orden y el taller (solo si estaban vacíos).
--
-- SECURITY DEFINER: quien cambia la orden (jefe de mantenimiento) puede no
-- tener permiso RLS de escritura sobre la avería; la sincronización es interna.
-- =============================================

-- 1. Garantía
CREATE OR REPLACE FUNCTION public.fn_tordenes_calcular_garantia()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = public
AS $$
DECLARE
  v_base TIMESTAMPTZ := coalesce(NEW.fecha_finalizacion, NEW.fecha_cierre);
BEGIN
  IF coalesce(NEW.garantia_meses, 0) > 0 AND v_base IS NOT NULL THEN
    NEW.fecha_fin_garantia := v_base + make_interval(months => NEW.garantia_meses);
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_tordenes_garantia ON public.tordenes_reparacion;
CREATE TRIGGER trg_tordenes_garantia
  BEFORE INSERT OR UPDATE OF garantia_meses, fecha_finalizacion, fecha_cierre, fecha_fin_garantia
  ON public.tordenes_reparacion
  FOR EACH ROW EXECUTE FUNCTION public.fn_tordenes_calcular_garantia();

-- 2 y 3. Sincronización con la avería y el mantenimiento de origen
CREATE OR REPLACE FUNCTION public.fn_tordenes_sincronizar_origen()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_taller TEXT;
  v_terminada BOOLEAN := NEW.estado IN ('finalizada', 'cerrada');
BEGIN
  SELECT nombre INTO v_taller FROM ttalleres WHERE id = NEW.taller_id;

  IF NEW.incidencia_id IS NOT NULL AND v_terminada
     AND (TG_OP = 'INSERT'
          OR OLD.estado IS DISTINCT FROM NEW.estado
          OR OLD.costo_total IS DISTINCT FROM NEW.costo_total
          OR OLD.incidencia_id IS DISTINCT FROM NEW.incidencia_id) THEN
    UPDATE incidencias_vehiculos
       SET costo_reparacion = NEW.costo_total,
           taller_responsable = coalesce(nullif(trim(taller_responsable), ''), v_taller),
           solucion_aplicada = coalesce(nullif(trim(solucion_aplicada), ''), nullif(trim(NEW.trabajos_realizados), ''))
     WHERE id = NEW.incidencia_id;
  END IF;

  IF NEW.mantenimiento_id IS NOT NULL
     AND (TG_OP = 'INSERT' OR OLD.mantenimiento_id IS DISTINCT FROM NEW.mantenimiento_id
          OR OLD.taller_id IS DISTINCT FROM NEW.taller_id) THEN
    UPDATE tmantenimientos
       SET numero_orden = coalesce(nullif(trim(numero_orden), ''), NEW.numero_orden),
           taller = coalesce(nullif(trim(taller), ''), v_taller)
     WHERE id = NEW.mantenimiento_id;
  END IF;

  RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS trg_tordenes_sincronizar_origen ON public.tordenes_reparacion;
CREATE TRIGGER trg_tordenes_sincronizar_origen
  AFTER INSERT OR UPDATE ON public.tordenes_reparacion
  FOR EACH ROW EXECUTE FUNCTION public.fn_tordenes_sincronizar_origen();

-- Funciones de trigger: no ejecutables por RPC (test rls_por_rol, control 5)
REVOKE EXECUTE ON FUNCTION public.fn_tordenes_calcular_garantia() FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.fn_tordenes_sincronizar_origen() FROM PUBLIC, anon, authenticated;

-- Órdenes ya terminadas con garantía: rellenar la fecha de fin
UPDATE public.tordenes_reparacion
   SET fecha_fin_garantia = coalesce(fecha_finalizacion, fecha_cierre) + make_interval(months => garantia_meses)
 WHERE coalesce(garantia_meses, 0) > 0
   AND coalesce(fecha_finalizacion, fecha_cierre) IS NOT NULL
   AND fecha_fin_garantia IS NULL;
