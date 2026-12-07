-- Mensajes de tráfico al conductor: se guarda la prioridad (normal / importante /
-- urgente) en metadata.prioridad para que el móvil use icono y color distintos.
-- Se elimina la firma de 3 parámetros: con el nuevo parámetro opcional sería ambigua.

DROP FUNCTION IF EXISTS public.fn_notificar_conductor(uuid, text, text);

CREATE OR REPLACE FUNCTION public.fn_notificar_conductor(
  p_personal_id uuid,
  p_titulo text,
  p_mensaje text,
  p_prioridad text DEFAULT 'normal'
)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_usuario uuid;
  v_id uuid;
  v_prioridad text := LOWER(COALESCE(NULLIF(TRIM(p_prioridad), ''), 'normal'));
BEGIN
  PERFORM public.fn_exigir_misma_empresa('tpersonal', p_personal_id);
  IF NOT public.fn_rol_en(ARRAY['admin', 'jefe_personal', 'jefe_trafico', 'coordinador']) THEN
    RAISE EXCEPTION 'No tienes permiso para notificar a conductores' USING ERRCODE = '42501';
  END IF;

  IF COALESCE(TRIM(p_mensaje), '') = '' THEN
    RAISE EXCEPTION 'El mensaje no puede estar vacío' USING ERRCODE = '22023';
  END IF;

  IF v_prioridad NOT IN ('normal', 'importante', 'urgente') THEN
    RAISE EXCEPTION 'Prioridad no válida: %', p_prioridad USING ERRCODE = '22023';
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
    jsonb_build_object(
      'origen', 'planificacion_trafico',
      'enviado_por', auth.uid(),
      'prioridad', v_prioridad
    )
  )
  RETURNING id INTO v_id;

  RETURN v_id;
END;
$function$;

REVOKE ALL ON FUNCTION public.fn_notificar_conductor(uuid, text, text, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_notificar_conductor(uuid, text, text, text) TO authenticated, service_role;
