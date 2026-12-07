-- =====================================================================
-- Fichajes de los conductores para el panel "Conductores de turno"
-- (Planificar servicios, web)
-- =====================================================================
-- La RLS de registros_horarios solo deja leer a admin y jefe_personal, pero
-- el panel lo usan también jefe_trafico y coordinador. En vez de ampliar la
-- RLS (los fichajes llevan GPS), esta función devuelve SOLO lo necesario para
-- saber si el conductor está en turno: id, persona, tipo y hora.
-- =====================================================================

CREATE OR REPLACE FUNCTION public.fn_fichajes_conductores(
  p_personal_ids UUID[],
  p_desde TIMESTAMPTZ,
  p_hasta TIMESTAMPTZ
)
RETURNS TABLE (id UUID, personal_id UUID, tipo TEXT, fecha_hora TIMESTAMPTZ)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
  SELECT r.id, r.personal_id, r.tipo, r.fecha_hora
  FROM public.registros_horarios r
  WHERE public.fn_rol_en(ARRAY['admin', 'jefe_personal', 'jefe_trafico', 'coordinador'])
    AND r.personal_id = ANY (p_personal_ids)
    AND r.fecha_hora BETWEEN p_desde AND p_hasta
    AND COALESCE(r.activo, TRUE)
  ORDER BY r.fecha_hora;
$$;

REVOKE EXECUTE ON FUNCTION public.fn_fichajes_conductores(UUID[], TIMESTAMPTZ, TIMESTAMPTZ) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_fichajes_conductores(UUID[], TIMESTAMPTZ, TIMESTAMPTZ) TO authenticated;
