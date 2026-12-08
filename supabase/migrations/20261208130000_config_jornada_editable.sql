-- Lectura/edición de la configuración de avisos de jornada desde la web
-- (empresas.configuracion->'jornada'). Lectura: propia empresa o superadmin.
-- Escritura: admin, jefe_personal, jefe_trafico o coordinador de la empresa, o superadmin.
DROP FUNCTION IF EXISTS public.fn_config_jornada();

CREATE OR REPLACE FUNCTION public.fn_config_jornada(p_empresa_id uuid DEFAULT NULL)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_empresa uuid := COALESCE(p_empresa_id, public.fn_mi_empresa_id());
BEGIN
  IF v_empresa IS DISTINCT FROM public.fn_mi_empresa_id() AND NOT public.fn_es_superadmin() THEN
    RAISE EXCEPTION 'No puedes consultar la configuración de otra empresa' USING ERRCODE = '42501';
  END IF;
  RETURN public.fn_config_jornada_empresa(v_empresa);
END;
$function$;

REVOKE ALL ON FUNCTION public.fn_config_jornada(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_config_jornada(uuid) TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.fn_guardar_config_jornada(p_config jsonb, p_empresa_id uuid DEFAULT NULL)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_empresa uuid := COALESCE(p_empresa_id, public.fn_mi_empresa_id());
  v_intervalo integer := (p_config ->> 'intervalo_min')::integer;
  v_max integer := (p_config ->> 'max_avisos')::integer;
  v_previo integer := (p_config ->> 'aviso_previo_min')::integer;
  v_tolerancia integer := (p_config ->> 'tolerancia_min')::integer;
  v_coordinacion integer := (p_config ->> 'aviso_coordinacion_min')::integer;
BEGIN
  IF public.fn_es_superadmin() THEN
    NULL;
  ELSIF v_empresa IS DISTINCT FROM public.fn_mi_empresa_id()
     OR NOT public.fn_rol_en(ARRAY['admin', 'jefe_personal', 'jefe_trafico', 'coordinador']) THEN
    RAISE EXCEPTION 'No tienes permiso para cambiar la configuración de jornada' USING ERRCODE = '42501';
  END IF;

  IF v_empresa IS NULL THEN
    RAISE EXCEPTION 'Empresa no encontrada' USING ERRCODE = 'P0002';
  END IF;

  IF v_intervalo IS NULL OR v_intervalo NOT BETWEEN 5 AND 120 THEN
    RAISE EXCEPTION 'El intervalo debe estar entre 5 y 120 minutos' USING ERRCODE = '22023';
  END IF;
  IF v_max IS NULL OR v_max NOT BETWEEN 0 AND 24 THEN
    RAISE EXCEPTION 'El número de avisos debe estar entre 0 y 24' USING ERRCODE = '22023';
  END IF;
  IF v_previo IS NULL OR v_previo NOT BETWEEN 0 AND 120 THEN
    RAISE EXCEPTION 'El aviso previo debe estar entre 0 y 120 minutos' USING ERRCODE = '22023';
  END IF;
  IF v_tolerancia IS NULL OR v_tolerancia NOT BETWEEN 0 AND 120 THEN
    RAISE EXCEPTION 'La tolerancia debe estar entre 0 y 120 minutos' USING ERRCODE = '22023';
  END IF;
  IF v_coordinacion IS NULL OR v_coordinacion NOT BETWEEN 15 AND 720 THEN
    RAISE EXCEPTION 'El aviso a coordinación debe estar entre 15 y 720 minutos' USING ERRCODE = '22023';
  END IF;

  UPDATE empresas
  SET configuracion = jsonb_set(
        COALESCE(configuracion, '{}'::jsonb),
        '{jornada}',
        jsonb_build_object(
          'intervalo_min', v_intervalo,
          'max_avisos', v_max,
          'aviso_previo_min', v_previo,
          'tolerancia_min', v_tolerancia,
          'aviso_coordinacion_min', v_coordinacion
        )
      ),
      updated_at = now()
  WHERE id = v_empresa;

  RETURN public.fn_config_jornada_empresa(v_empresa);
END;
$function$;

REVOKE ALL ON FUNCTION public.fn_guardar_config_jornada(jsonb, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_guardar_config_jornada(jsonb, uuid) TO authenticated, service_role;
