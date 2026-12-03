-- =============================================
-- SEGURIDAD (auditoría 2026-12): funciones expuestas por RPC
--
-- 1. La 033 intentó quitar EXECUTE a PUBLIC con
--    ALTER DEFAULT PRIVILEGES IN SCHEMA public ..., pero a nivel de esquema
--    solo se pueden AÑADIR privilegios; el EXECUTE a PUBLIC es global y
--    seguía aplicándose. Toda función creada después quedaba abierta a anon.
--    Se corrige con el default global del rol creador (postgres).
-- 2. Se repite el barrido de la 033 sobre las funciones creadas desde entonces:
--    anon fuera (salvo get_email_by_dni) y triggers fuera de authenticated.
-- 3. Funciones internas que ninguna app llama por RPC: solo service_role.
-- 4. Funciones que reciben p_usuario_id: el usuario indicado debe ser el que
--    llama (auth.uid()). Con service_role (auth.uid() nulo) se permite.
-- =============================================

-- 1. Default global: las funciones nuevas de postgres no serán ejecutables por PUBLIC/anon
ALTER DEFAULT PRIVILEGES FOR ROLE postgres REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres REVOKE EXECUTE ON FUNCTIONS FROM anon;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres GRANT EXECUTE ON FUNCTIONS TO authenticated, service_role;

-- 2. Barrido sobre las funciones existentes
DO $$
DECLARE
  f RECORD;
  v_sig TEXT;
BEGIN
  FOR f IN
    SELECT p.proname,
           pg_get_function_identity_arguments(p.oid) AS args,
           pg_get_function_result(p.oid) AS ret
      FROM pg_proc p
     WHERE p.pronamespace = 'public'::regnamespace
       AND p.prokind = 'f'
       AND NOT EXISTS (SELECT 1 FROM pg_depend d WHERE d.objid = p.oid AND d.deptype = 'e')
  LOOP
    v_sig := format('public.%I(%s)', f.proname, f.args);

    IF f.proname <> 'get_email_by_dni' THEN
      EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon', v_sig);
    END IF;

    -- Los triggers se disparan sin necesitar EXECUTE: nadie debe poder llamarlos por RPC
    IF f.ret = 'trigger' THEN
      EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM authenticated', v_sig);
    END IF;

    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO service_role', v_sig);
  END LOOP;
END $$;

-- 3. Funciones internas o heredadas sin uso desde las apps
--    (crear_notificacion la usan notificar_jefes_personal_*, que son SECURITY DEFINER
--     y se ejecutan como su propietario, así que no necesitan el permiso del usuario)
REVOKE EXECUTE ON FUNCTION public.crear_notificacion(uuid, text, text, text, text, text, jsonb) FROM authenticated;
REVOKE EXECUTE ON FUNCTION public.notificar_jefes_personal_ausencia(text, text, date, date, text) FROM authenticated;
REVOKE EXECUTE ON FUNCTION public.notificar_jefes_personal_vacacion(text, text, date, date, integer) FROM authenticated;
REVOKE EXECUTE ON FUNCTION public.check_user_permission(uuid, text, text) FROM authenticated;
REVOKE EXECUTE ON FUNCTION public.get_user_modules(uuid) FROM authenticated;
REVOKE EXECUTE ON FUNCTION public.get_user_permissions_summary(uuid) FROM authenticated;

-- 4. Guardia: el usuario indicado debe ser el que llama
CREATE OR REPLACE FUNCTION public.fn_exigir_mismo_usuario(p_usuario_id uuid)
RETURNS boolean
LANGUAGE plpgsql
STABLE
SET search_path = public
AS $$
BEGIN
  IF auth.uid() IS NOT NULL AND p_usuario_id IS DISTINCT FROM auth.uid() THEN
    RAISE EXCEPTION 'Permiso denegado: solo puedes consultar o modificar tus propios datos'
      USING ERRCODE = '42501';
  END IF;
  RETURN true;
END;
$$;

COMMENT ON FUNCTION public.fn_exigir_mismo_usuario(uuid) IS
  'Lanza 42501 si p_usuario_id no es el usuario autenticado. Con service_role (sin auth.uid()) no restringe.';

REVOKE EXECUTE ON FUNCTION public.fn_exigir_mismo_usuario(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_exigir_mismo_usuario(uuid) TO authenticated, service_role;

-- 4.1 Escritura sobre datos de otro usuario
CREATE OR REPLACE FUNCTION public.marcar_alerta_vista(p_usuario_id uuid, p_tipo_alerta text, p_entidad_id uuid)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
DECLARE
  v_registro_id UUID;
BEGIN
  PERFORM public.fn_exigir_mismo_usuario(p_usuario_id);

  INSERT INTO public.ambutrack_alertas_caducidad_vistas (usuario_id, tipo_alerta, entidad_id, fecha_visualizacion)
  VALUES (p_usuario_id, p_tipo_alerta, p_entidad_id, CURRENT_DATE)
  ON CONFLICT (usuario_id, tipo_alerta, entidad_id, fecha_visualizacion)
  DO UPDATE SET created_at = NOW()
  RETURNING id INTO v_registro_id;

  RETURN v_registro_id;
END;
$$;

CREATE OR REPLACE FUNCTION public.guardar_umbrales_usuario(
  p_usuario_id uuid, p_umbral_seguro integer DEFAULT 30, p_umbral_itv integer DEFAULT 60,
  p_umbral_homologacion integer DEFAULT 90, p_umbral_mantenimiento integer DEFAULT 7,
  p_mostrar_dialogo_inicio boolean DEFAULT true, p_mostrar_badge_appbar boolean DEFAULT true,
  p_mostrar_card_dashboard boolean DEFAULT true, p_umbral_critico_global integer DEFAULT 7)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
DECLARE
  v_config_id UUID;
BEGIN
  PERFORM public.fn_exigir_mismo_usuario(p_usuario_id);

  INSERT INTO public.ambutrack_alertas_umbrales_config (
    usuario_id, umbral_seguro, umbral_itv, umbral_homologacion, umbral_mantenimiento,
    mostrar_dialogo_inicio, mostrar_badge_appbar, mostrar_card_dashboard, umbral_critico_global
  ) VALUES (
    p_usuario_id, p_umbral_seguro, p_umbral_itv, p_umbral_homologacion, p_umbral_mantenimiento,
    p_mostrar_dialogo_inicio, p_mostrar_badge_appbar, p_mostrar_card_dashboard, p_umbral_critico_global
  )
  ON CONFLICT (usuario_id) DO UPDATE SET
    umbral_seguro = EXCLUDED.umbral_seguro,
    umbral_itv = EXCLUDED.umbral_itv,
    umbral_homologacion = EXCLUDED.umbral_homologacion,
    umbral_mantenimiento = EXCLUDED.umbral_mantenimiento,
    mostrar_dialogo_inicio = EXCLUDED.mostrar_dialogo_inicio,
    mostrar_badge_appbar = EXCLUDED.mostrar_badge_appbar,
    mostrar_card_dashboard = EXCLUDED.mostrar_card_dashboard,
    umbral_critico_global = EXCLUDED.umbral_critico_global
  RETURNING id INTO v_config_id;

  RETURN v_config_id;
END;
$$;

CREATE OR REPLACE FUNCTION public.resetear_umbrales_usuario(p_usuario_id uuid)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
BEGIN
  PERFORM public.fn_exigir_mismo_usuario(p_usuario_id);
  DELETE FROM public.ambutrack_alertas_umbrales_config WHERE usuario_id = p_usuario_id;
  RETURN true;
END;
$$;

CREATE OR REPLACE FUNCTION public.resetear_vistas_usuario(p_usuario_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
BEGIN
  PERFORM public.fn_exigir_mismo_usuario(p_usuario_id);
  DELETE FROM public.ambutrack_alertas_caducidad_vistas WHERE usuario_id = p_usuario_id;
END;
$$;

-- 4.2 Lectura de datos de otro usuario
CREATE OR REPLACE FUNCTION public.obtener_umbrales_usuario(p_usuario_id uuid)
RETURNS TABLE(umbral_seguro integer, umbral_itv integer, umbral_homologacion integer,
              umbral_mantenimiento integer, mostrar_dialogo_inicio boolean, mostrar_badge_appbar boolean,
              mostrar_card_dashboard boolean, umbral_critico_global integer)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
BEGIN
  PERFORM public.fn_exigir_mismo_usuario(p_usuario_id);

  RETURN QUERY
  SELECT config.umbral_seguro, config.umbral_itv, config.umbral_homologacion, config.umbral_mantenimiento,
         config.mostrar_dialogo_inicio, config.mostrar_badge_appbar, config.mostrar_card_dashboard,
         config.umbral_critico_global
    FROM public.ambutrack_alertas_umbrales_config config
   WHERE config.usuario_id = p_usuario_id;

  IF NOT FOUND THEN
    RETURN QUERY SELECT 30, 60, 90, 7, true, true, true, 7;
  END IF;
END;
$$;

CREATE OR REPLACE FUNCTION public.alerta_fue_vista_hoy(p_usuario_id uuid, p_tipo_alerta text, p_entidad_id uuid)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
BEGIN
  PERFORM public.fn_exigir_mismo_usuario(p_usuario_id);

  RETURN EXISTS (
    SELECT 1 FROM public.ambutrack_alertas_caducidad_vistas
     WHERE usuario_id = p_usuario_id
       AND tipo_alerta = p_tipo_alerta
       AND entidad_id = p_entidad_id
       AND fecha_visualizacion = CURRENT_DATE
  );
END;
$$;

-- p_usuario_id es opcional en las de alertas: solo se valida si viene informado
CREATE OR REPLACE FUNCTION public.obtener_alertas_activas(
  p_usuario_id uuid DEFAULT NULL::uuid, p_umbral_seguro integer DEFAULT 90, p_umbral_itv integer DEFAULT 90,
  p_umbral_homologacion integer DEFAULT 90, p_umbral_mantenimiento integer DEFAULT 90,
  p_incluir_vistas boolean DEFAULT true)
RETURNS TABLE(tipo_alerta text, entidad_id text, entidad_key text, entidad_nombre text, fecha_caducidad date,
              dias_restantes integer, severidad text, tabla_origen text, es_critica boolean, prioridad integer)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF p_usuario_id IS NOT NULL THEN
    PERFORM public.fn_exigir_mismo_usuario(p_usuario_id);
  END IF;

  RETURN QUERY
  SELECT v.tipo_alerta::TEXT, v.entidad_id::TEXT, v.entidad_key::TEXT, v.entidad_nombre::TEXT,
         v.fecha_caducidad::DATE, v.dias_restantes::INTEGER, v.severidad::TEXT, v.tabla_origen::TEXT,
         v.es_critica::BOOLEAN, v.prioridad::INTEGER
    FROM public.vw_alertas_caducidad_activas v
   WHERE (
           (v.tipo_alerta = 'seguro' AND v.dias_restantes <= p_umbral_seguro) OR
           (v.tipo_alerta = 'itv' AND v.dias_restantes <= p_umbral_itv) OR
           (v.tipo_alerta = 'homologacion' AND v.dias_restantes <= p_umbral_homologacion) OR
           (v.tipo_alerta = 'revision_tecnica' AND v.dias_restantes <= p_umbral_itv) OR
           (v.tipo_alerta = 'revision' AND v.dias_restantes <= p_umbral_itv) OR
           (v.tipo_alerta = 'mantenimiento' AND v.dias_restantes <= p_umbral_mantenimiento) OR
           (v.tipo_alerta = 'equipamiento' AND v.dias_restantes <= 30)
         )
     AND (
           p_incluir_vistas = true
           OR p_usuario_id IS NULL
           OR NOT EXISTS (
             SELECT 1 FROM public.ambutrack_alertas_caducidad_vistas av
              WHERE av.usuario_id = p_usuario_id
                AND av.tipo_alerta = v.tipo_alerta
                AND av.entidad_id = v.entidad_id
                AND av.fecha_visualizacion = CURRENT_DATE
           )
         )
   ORDER BY v.prioridad ASC, v.dias_restantes ASC;
END;
$$;

CREATE OR REPLACE FUNCTION public.obtener_alertas_criticas(p_usuario_id uuid DEFAULT NULL::uuid)
RETURNS TABLE(tipo_alerta text, entidad_id text, entidad_key text, entidad_nombre text, fecha_caducidad date,
              dias_restantes integer, severidad text, tabla_origen text, es_critica boolean, prioridad integer)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF p_usuario_id IS NOT NULL THEN
    PERFORM public.fn_exigir_mismo_usuario(p_usuario_id);
  END IF;

  RETURN QUERY
  SELECT va.tipo_alerta::TEXT, va.entidad_id::TEXT, va.entidad_key::TEXT, va.entidad_nombre::TEXT,
         va.fecha_caducidad::DATE, va.dias_restantes::INTEGER, va.severidad::TEXT, va.tabla_origen::TEXT,
         va.es_critica::BOOLEAN, va.prioridad::INTEGER
    FROM public.vw_alertas_caducidad_activas va
   WHERE va.es_critica = true
     AND va.dias_restantes <= 7
     AND (
           p_usuario_id IS NULL
           OR NOT EXISTS (
             SELECT 1 FROM public.ambutrack_alertas_caducidad_vistas av
              WHERE av.usuario_id = p_usuario_id
                AND av.tipo_alerta = va.tipo_alerta
                AND av.entidad_id = va.entidad_id
                AND av.fecha_visualizacion = CURRENT_DATE
           )
         )
   ORDER BY va.prioridad ASC, va.dias_restantes ASC;
END;
$$;
-- obtener_resumen_alertas delega en obtener_alertas_activas, que ya valida.
