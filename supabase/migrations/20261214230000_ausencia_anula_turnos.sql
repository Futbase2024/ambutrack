-- Una ausencia o vacaciones APROBADAS anulan los turnos de esa persona en esos días.
--
-- - Anular = borrado lógico (turnos.activo = false), igual que el borrado desde la app.
-- - Día del turno = día en que empieza en hora de Madrid (como TurnoAusenciasChecker).
-- - Los turnos ya iniciados (con fichaje en inicios_turno) no se tocan.
-- - En observaciones queda el motivo: "[Anulado: Baja Médica]".

CREATE OR REPLACE FUNCTION public.fn_ausencia_anula_turnos()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
DECLARE
  v_motivo text;
BEGIN
  IF NEW.activo IS NOT TRUE OR lower(NEW.estado::text) <> 'aprobada' THEN
    RETURN NEW;
  END IF;

  -- Sin cambios relevantes en una ausencia ya aprobada: nada que hacer
  IF TG_OP = 'UPDATE'
     AND OLD.activo IS TRUE AND lower(OLD.estado::text) = 'aprobada'
     AND OLD.fecha_inicio = NEW.fecha_inicio AND OLD.fecha_fin = NEW.fecha_fin
     AND OLD.id_personal = NEW.id_personal THEN
    RETURN NEW;
  END IF;

  IF TG_TABLE_NAME = 'vacaciones' THEN
    v_motivo := 'Vacaciones';
  ELSE
    SELECT nombre INTO v_motivo FROM public.tipos_ausencia WHERE id = NEW.id_tipo_ausencia;
  END IF;

  UPDATE public.turnos t
     SET activo = false,
         "updatedAt" = now(),
         observaciones = trim(concat_ws(' ', t.observaciones, '[Anulado: ' || coalesce(v_motivo, 'Ausencia') || ']'))
   WHERE t.activo
     AND t."idPersonal" = NEW.id_personal::text
     AND (t."fechaInicio" AT TIME ZONE 'Europe/Madrid')::date
         BETWEEN (NEW.fecha_inicio AT TIME ZONE 'UTC')::date AND (NEW.fecha_fin AT TIME ZONE 'UTC')::date
     AND NOT EXISTS (SELECT 1 FROM public.inicios_turno i WHERE i.turno_id = t.id);

  RETURN NEW;
END;
$$;

COMMENT ON FUNCTION public.fn_ausencia_anula_turnos() IS
  'Al aprobar una ausencia o vacaciones, anula (activo=false) los turnos no iniciados de esa persona en esos días';

DROP TRIGGER IF EXISTS trg_ausencia_anula_turnos ON public.ausencias;
CREATE TRIGGER trg_ausencia_anula_turnos
  AFTER INSERT OR UPDATE OF estado, activo, fecha_inicio, fecha_fin, id_personal ON public.ausencias
  FOR EACH ROW EXECUTE FUNCTION public.fn_ausencia_anula_turnos();

DROP TRIGGER IF EXISTS trg_vacaciones_anula_turnos ON public.vacaciones;
CREATE TRIGGER trg_vacaciones_anula_turnos
  AFTER INSERT OR UPDATE OF estado, activo, fecha_inicio, fecha_fin, id_personal ON public.vacaciones
  FOR EACH ROW EXECUTE FUNCTION public.fn_ausencia_anula_turnos();

-- Limpieza de los choques que ya existían: solo turnos de hoy en adelante y no iniciados
WITH aus AS (
  SELECT a.id_personal, a.fecha_inicio, a.fecha_fin, ta.nombre AS motivo
    FROM public.ausencias a
    LEFT JOIN public.tipos_ausencia ta ON ta.id = a.id_tipo_ausencia
   WHERE a.activo AND lower(a.estado::text) = 'aprobada'
  UNION ALL
  SELECT v.id_personal, v.fecha_inicio, v.fecha_fin, 'Vacaciones'
    FROM public.vacaciones v
   WHERE v.activo AND lower(v.estado::text) = 'aprobada'
)
UPDATE public.turnos t
   SET activo = false,
       "updatedAt" = now(),
       observaciones = trim(concat_ws(' ', t.observaciones, '[Anulado: ' || coalesce(aus.motivo, 'Ausencia') || ']'))
  FROM aus
 WHERE t.activo
   AND t."idPersonal" = aus.id_personal::text
   AND (t."fechaInicio" AT TIME ZONE 'Europe/Madrid')::date >= (now() AT TIME ZONE 'Europe/Madrid')::date
   AND (t."fechaInicio" AT TIME ZONE 'Europe/Madrid')::date
       BETWEEN (aus.fecha_inicio AT TIME ZONE 'UTC')::date AND (aus.fecha_fin AT TIME ZONE 'UTC')::date
   AND NOT EXISTS (SELECT 1 FROM public.inicios_turno i WHERE i.turno_id = t.id);
