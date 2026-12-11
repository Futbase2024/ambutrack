-- =============================================================================
-- Auditoría 11/12/2026 — bloque 6: regresiones de seguridad y rendimiento
-- (docs/auditoria/AUDITORIA_2026-12.md, puntos 6.1 a 6.5)
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 6.1 Funciones de trigger ejecutables por RPC (14 nuevas desde la 064)
-- -----------------------------------------------------------------------------
DO $$
DECLARE
  r record;
BEGIN
  FOR r IN
    SELECT p.oid::regprocedure AS fn
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND p.prorettype = 'trigger'::regtype
  LOOP
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', r.fn);
  END LOOP;
END $$;

-- Causa raíz: Supabase concede EXECUTE a authenticated en cada función nueva.
-- Este event trigger retira el permiso a las funciones de trigger en cuanto se crean
-- (CREATE FUNCTION y CREATE OR REPLACE FUNCTION), así que el fallo no vuelve a aparecer.
CREATE OR REPLACE FUNCTION public.fn_evt_cerrar_funciones_trigger()
RETURNS event_trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  r record;
BEGIN
  FOR r IN
    SELECT c.objid
    FROM pg_event_trigger_ddl_commands() c
    JOIN pg_proc p ON p.oid = c.objid
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE c.classid = 'pg_proc'::regclass
      AND n.nspname = 'public'
      AND p.prorettype = 'trigger'::regtype
  LOOP
    EXECUTE format(
      'REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated',
      r.objid::regprocedure
    );
  END LOOP;
END $$;

REVOKE EXECUTE ON FUNCTION public.fn_evt_cerrar_funciones_trigger() FROM PUBLIC, anon, authenticated;

DROP EVENT TRIGGER IF EXISTS evt_cerrar_funciones_trigger;
CREATE EVENT TRIGGER evt_cerrar_funciones_trigger
  ON ddl_command_end
  WHEN TAG IN ('CREATE FUNCTION')
  EXECUTE FUNCTION public.fn_evt_cerrar_funciones_trigger();

-- -----------------------------------------------------------------------------
-- 6.2 search_path fijo
-- -----------------------------------------------------------------------------
ALTER FUNCTION public.fn_rango_severidad(text) SET search_path = '';

-- -----------------------------------------------------------------------------
-- 6.3 Índices duplicados de empresa_id (creados dos veces por la multiempresa).
--     Se conserva el más usado; ninguno respalda una restricción.
-- -----------------------------------------------------------------------------
DROP INDEX IF EXISTS public.idx_tvehiculos_empresa_id;
DROP INDEX IF EXISTS public.idx_tmantenimientos_empresa_id;
DROP INDEX IF EXISTS public.idx_taverias_empresa_id;
DROP INDEX IF EXISTS public.idx_titv_revisiones_empresa_id;
DROP INDEX IF EXISTS public.idx_tconsumo_combustible_empresa_id;
DROP INDEX IF EXISTS public.idx_tequipamiento_vehiculo_empresa_id;
DROP INDEX IF EXISTS public.idx_thistorial_ubicaciones_empresa_id;
DROP INDEX IF EXISTS public.idx_tdocumentos_vehiculo_empresa_id;
DROP INDEX IF EXISTS public.idx_incidencias_empresa;
DROP INDEX IF EXISTS public.idx_checklists_empresa;
DROP INDEX IF EXISTS public.idx_fk_plantilla_checklist_vehiculo_empresa_id;
DROP INDEX IF EXISTS public.idx_tproveedores_empresa;
DROP INDEX IF EXISTS public.idx_tordenes_empresa;
DROP INDEX IF EXISTS public.idx_talertas_mant_empresa;

-- -----------------------------------------------------------------------------
-- 6.4 Claves foráneas sin índice (no de auditoría)
-- -----------------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_cupos_ausencia_personal_empresa
  ON public.cupos_ausencia_personal (empresa_id);
CREATE INDEX IF NOT EXISTS idx_incidencias_empresa_id
  ON public.incidencias (empresa_id);
CREATE INDEX IF NOT EXISTS idx_jp_correcciones_fichaje_inicio_turno
  ON public.jp_correcciones_fichaje (inicio_turno_id);
CREATE INDEX IF NOT EXISTS idx_plantilla_checklist_vehiculo_producto
  ON public.plantilla_checklist_vehiculo (producto_id);
CREATE INDEX IF NOT EXISTS idx_solicitudes_reposicion_lote_vehiculo
  ON public.solicitudes_reposicion (lote_vehiculo_id);
CREATE INDEX IF NOT EXISTS idx_solicitudes_reposicion_movimiento
  ON public.solicitudes_reposicion (movimiento_id);
CREATE INDEX IF NOT EXISTS idx_solicitudes_reposicion_producto
  ON public.solicitudes_reposicion (producto_id);
CREATE INDEX IF NOT EXISTS idx_solicitudes_reposicion_stock_vehiculo
  ON public.solicitudes_reposicion (stock_vehiculo_id);
CREATE INDEX IF NOT EXISTS idx_traslados_incidencias_motivo
  ON public.traslados_incidencias (motivo_id);
CREATE INDEX IF NOT EXISTS idx_vehiculo_its_avisos_vehiculo
  ON public.vehiculo_its_avisos (vehiculo_id);

-- -----------------------------------------------------------------------------
-- 6.5 servicios: dos políticas SELECT permisivas → una sola (mismo resultado)
-- -----------------------------------------------------------------------------
DROP POLICY IF EXISTS "Managers can view servicios" ON public.servicios;
DROP POLICY IF EXISTS "Personal asignado can view servicios" ON public.servicios;

CREATE POLICY "Ver servicios" ON public.servicios
  FOR SELECT TO authenticated
  USING (
    (SELECT public.can_manage_servicios())
    OR EXISTS (
      SELECT 1
      FROM public.traslados t
      WHERE t.id_servicio = servicios.id
        AND (
          t.id_conductor = (SELECT public.fn_mi_personal_id())
          OR (SELECT public.fn_mi_personal_id()) = ANY (t.personal_asignado)
        )
    )
  );
