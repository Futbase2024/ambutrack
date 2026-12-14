-- Cuántos turnos anularía una ausencia/vacaciones aprobada (misma regla que
-- fn_ausencia_anula_turnos): turnos activos y no iniciados de la persona cuyo
-- día de inicio (hora de Madrid) cae entre p_desde y p_hasta.
-- Se usa para avisar antes de aprobar. SECURITY INVOKER: respeta la RLS de turnos.
CREATE OR REPLACE FUNCTION public.fn_turnos_que_anula_ausencia(
  p_id_personal uuid,
  p_desde date,
  p_hasta date
)
RETURNS integer
LANGUAGE sql
STABLE
SET search_path TO 'public'
AS $$
  SELECT count(*)::integer
    FROM public.turnos t
   WHERE t.activo
     AND t."idPersonal" = p_id_personal::text
     AND (t."fechaInicio" AT TIME ZONE 'Europe/Madrid')::date BETWEEN p_desde AND p_hasta
     AND NOT EXISTS (SELECT 1 FROM public.inicios_turno i WHERE i.turno_id = t.id);
$$;

GRANT EXECUTE ON FUNCTION public.fn_turnos_que_anula_ausencia(uuid, date, date) TO authenticated;
