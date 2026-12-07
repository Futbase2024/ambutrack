-- Mensaje de tráfico al móvil de un conductor desde la jornada del conductor
-- (planificación web). tnotificaciones no admite INSERT directo y
-- crear_notificacion no es ejecutable por authenticated: esta función solo
-- la pueden usar roles de coordinación y resuelve ella misma el usuario
-- destino a partir del personal. El push lo manda trg_encolar_push_notificacion.
CREATE OR REPLACE FUNCTION public.fn_notificar_conductor(
  p_personal_id uuid,
  p_titulo text,
  p_mensaje text
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_usuario uuid;
  v_id uuid;
BEGIN
  IF NOT public.fn_rol_en(ARRAY['admin', 'jefe_personal', 'jefe_trafico', 'coordinador']) THEN
    RAISE EXCEPTION 'No tienes permiso para notificar a conductores' USING ERRCODE = '42501';
  END IF;

  IF COALESCE(TRIM(p_mensaje), '') = '' THEN
    RAISE EXCEPTION 'El mensaje no puede estar vacío' USING ERRCODE = '22023';
  END IF;

  SELECT usuario_id INTO v_usuario
  FROM tpersonal
  WHERE id = p_personal_id AND COALESCE(activo, TRUE);

  IF v_usuario IS NULL THEN
    RAISE EXCEPTION 'El conductor no tiene usuario en la app' USING ERRCODE = 'P0002';
  END IF;

  INSERT INTO tnotificaciones (usuario_destino_id, tipo, titulo, mensaje, entidad_tipo, entidad_id, metadata)
  VALUES (
    v_usuario,
    'alerta',
    LEFT(COALESCE(NULLIF(TRIM(p_titulo), ''), 'Mensaje de tráfico'), 120),
    LEFT(TRIM(p_mensaje), 1000),
    'personal',
    p_personal_id::text,
    jsonb_build_object('origen', 'planificacion_trafico', 'enviado_por', auth.uid())
  )
  RETURNING id INTO v_id;

  RETURN v_id;
END;
$$;

REVOKE ALL ON FUNCTION public.fn_notificar_conductor(uuid, text, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_notificar_conductor(uuid, text, text) TO authenticated;
