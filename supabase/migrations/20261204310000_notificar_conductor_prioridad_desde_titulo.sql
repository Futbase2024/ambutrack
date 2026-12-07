-- Si el cliente no envía p_prioridad (web antigua), se deduce del título que
-- pone la web ("URGENTE · Tráfico", "Aviso importante de tráfico"). Antes se
-- asumía 'normal' y todos los mensajes salían iguales en el móvil.

CREATE OR REPLACE FUNCTION public.fn_notificar_conductor(
  p_personal_id uuid,
  p_titulo text,
  p_mensaje text,
  p_prioridad text DEFAULT NULL
)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_usuario uuid;
  v_id uuid;
  v_prioridad text := LOWER(NULLIF(TRIM(p_prioridad), ''));
BEGIN
  PERFORM public.fn_exigir_misma_empresa('tpersonal', p_personal_id);
  IF NOT public.fn_rol_en(ARRAY['admin', 'jefe_personal', 'jefe_trafico', 'coordinador']) THEN
    RAISE EXCEPTION 'No tienes permiso para notificar a conductores' USING ERRCODE = '42501';
  END IF;

  IF COALESCE(TRIM(p_mensaje), '') = '' THEN
    RAISE EXCEPTION 'El mensaje no puede estar vacío' USING ERRCODE = '22023';
  END IF;

  IF v_prioridad IS NULL THEN
    v_prioridad := CASE
      WHEN p_titulo ILIKE '%urgente%' THEN 'urgente'
      WHEN p_titulo ILIKE '%importante%' THEN 'importante'
      ELSE 'normal'
    END;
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

-- Corrige los mensajes ya enviados por la web antigua (guardados como 'normal')
UPDATE tnotificaciones
SET metadata = metadata || jsonb_build_object('prioridad',
  CASE WHEN titulo ILIKE '%urgente%' THEN 'urgente' ELSE 'importante' END)
WHERE metadata->>'origen' = 'planificacion_trafico'
  AND COALESCE(metadata->>'prioridad', 'normal') = 'normal'
  AND (titulo ILIKE '%urgente%' OR titulo ILIKE '%importante%');
