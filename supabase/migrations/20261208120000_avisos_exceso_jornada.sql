-- Avisos de exceso de jornada
--
-- 1. inicios_turno guarda la salida prevista (fin del turno) y, al cerrar,
--    los minutos de exceso y su motivo.
-- 2. Configuración por empresa en empresas.configuracion->'jornada'
--    (valores por defecto si no está definida).
-- 3. fn_registrar_fin_turno admite motivo de exceso y hora de salida declarada
--    ("olvidé fichar"). Los parámetros nuevos son opcionales: la app antigua sigue funcionando.
-- 4. Red de seguridad en servidor (pg_cron cada 5 min): si la jornada sigue
--    abierta pasado el umbral, avisa al trabajador y a coordinación (una vez).
--    Si el trabajador tiene un traslado en curso no se avisa (prolongación esperada).

-- ===== 1. Columnas =====
ALTER TABLE public.inicios_turno
  ADD COLUMN IF NOT EXISTS fin_previsto timestamptz,
  ADD COLUMN IF NOT EXISTS minutos_exceso integer,
  ADD COLUMN IF NOT EXISTS motivo_exceso text,
  ADD COLUMN IF NOT EXISTS motivo_exceso_detalle text,
  ADD COLUMN IF NOT EXISTS hora_salida_declarada timestamptz,
  ADD COLUMN IF NOT EXISTS aviso_exceso_at timestamptz;

ALTER TABLE public.inicios_turno DROP CONSTRAINT IF EXISTS inicios_turno_motivo_exceso_check;
ALTER TABLE public.inicios_turno ADD CONSTRAINT inicios_turno_motivo_exceso_check
  CHECK (motivo_exceso IS NULL OR motivo_exceso IN ('servicio_en_curso', 'relevo_tarde', 'olvido_fichar', 'otro'));

COMMENT ON COLUMN public.inicios_turno.fin_previsto IS 'Hora de salida prevista (fin del turno) al iniciar la jornada';
COMMENT ON COLUMN public.inicios_turno.minutos_exceso IS 'Minutos trabajados después de fin_previsto (entero, 0 si sale a su hora)';
COMMENT ON COLUMN public.inicios_turno.motivo_exceso IS 'servicio_en_curso | relevo_tarde | olvido_fichar | otro';
COMMENT ON COLUMN public.inicios_turno.hora_salida_declarada IS 'Hora real de salida declarada por el trabajador si olvidó fichar';
COMMENT ON COLUMN public.inicios_turno.aviso_exceso_at IS 'Cuándo avisó el servidor de jornada sin cerrar (solo una vez)';

CREATE INDEX IF NOT EXISTS idx_inicios_turno_abiertos_fin_previsto
  ON public.inicios_turno (fin_previsto)
  WHERE fin_turno_at IS NULL AND fin_previsto IS NOT NULL;

-- ===== 2. Configuración =====
-- Uso interno (cron y RPC): no se expone a clientes
CREATE OR REPLACE FUNCTION public.fn_config_jornada_empresa(p_empresa_id uuid)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  SELECT jsonb_build_object(
           'intervalo_min', 15,
           'max_avisos', 6,
           'aviso_previo_min', 10,
           'tolerancia_min', 10,
           'aviso_coordinacion_min', 90
         )
         || COALESCE(
              (SELECT CASE WHEN jsonb_typeof(e.configuracion -> 'jornada') = 'object'
                           THEN e.configuracion -> 'jornada' END
               FROM public.empresas e
               WHERE e.id = p_empresa_id),
              '{}'::jsonb)
$function$;

REVOKE ALL ON FUNCTION public.fn_config_jornada_empresa(uuid) FROM PUBLIC, anon, authenticated;

-- Configuración de la empresa del usuario autenticado
CREATE OR REPLACE FUNCTION public.fn_config_jornada()
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  SELECT public.fn_config_jornada_empresa(
    (SELECT u.empresa_id FROM public.usuarios u WHERE u.id = auth.uid())
  )
$function$;

REVOKE ALL ON FUNCTION public.fn_config_jornada() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_config_jornada() TO authenticated, service_role;

-- ===== 3. Fin de turno con exceso =====
DROP FUNCTION IF EXISTS public.fn_registrar_fin_turno(uuid, numeric, text, text);

CREATE OR REPLACE FUNCTION public.fn_registrar_fin_turno(
  p_inicio_id uuid,
  p_km_final numeric,
  p_foto_km_final_url text DEFAULT NULL,
  p_numeros_p10 text DEFAULT NULL,
  p_motivo_exceso text DEFAULT NULL,
  p_motivo_exceso_detalle text DEFAULT NULL,
  p_hora_salida_declarada timestamptz DEFAULT NULL
)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_km_inicial numeric;
  v_vehiculo_id uuid;
  v_fin_previsto timestamptz;
  v_creado timestamptz;
  v_salida timestamptz;
  v_motivo text := NULLIF(btrim(p_motivo_exceso), '');
BEGIN
  SELECT it.km_inicial, it.vehiculo_id, it.fin_previsto, it.created_at
    INTO v_km_inicial, v_vehiculo_id, v_fin_previsto, v_creado
  FROM inicios_turno it
  JOIN tpersonal p ON p.id = it.personal_id
  WHERE it.id = p_inicio_id AND p.usuario_id = auth.uid();

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Inicio de turno no encontrado o no pertenece al usuario';
  END IF;

  IF p_km_final IS NULL OR p_km_final < 0 THEN
    RAISE EXCEPTION 'Km final no válido';
  END IF;

  IF v_km_inicial IS NOT NULL AND p_km_final < v_km_inicial THEN
    RAISE EXCEPTION 'El km final (%) no puede ser menor que el inicial (%)', p_km_final, v_km_inicial;
  END IF;

  IF v_motivo IS NOT NULL AND v_motivo NOT IN ('servicio_en_curso', 'relevo_tarde', 'olvido_fichar', 'otro') THEN
    RAISE EXCEPTION 'Motivo de exceso no válido: %', v_motivo USING ERRCODE = '22023';
  END IF;

  -- La hora declarada solo vale para "olvidé fichar" y debe estar dentro de la jornada
  IF p_hora_salida_declarada IS NOT NULL THEN
    IF v_motivo IS DISTINCT FROM 'olvido_fichar' THEN
      RAISE EXCEPTION 'La hora de salida declarada solo se admite si olvidaste fichar' USING ERRCODE = '22023';
    END IF;
    IF p_hora_salida_declarada > now() OR p_hora_salida_declarada < v_creado THEN
      RAISE EXCEPTION 'La hora de salida declarada debe estar entre la entrada y ahora' USING ERRCODE = '22023';
    END IF;
  END IF;

  v_salida := COALESCE(p_hora_salida_declarada, now());

  UPDATE inicios_turno
  SET km_final = p_km_final,
      foto_km_final_url = COALESCE(p_foto_km_final_url, foto_km_final_url),
      numeros_p10 = NULLIF(btrim(p_numeros_p10), ''),
      fin_turno_at = now(),
      hora_salida_declarada = p_hora_salida_declarada,
      minutos_exceso = CASE
        WHEN v_fin_previsto IS NULL THEN NULL
        ELSE GREATEST(0, floor(extract(epoch FROM (v_salida - v_fin_previsto)) / 60))::integer
      END,
      motivo_exceso = v_motivo,
      motivo_exceso_detalle = CASE WHEN v_motivo IS NULL THEN NULL
                                   ELSE NULLIF(btrim(p_motivo_exceso_detalle), '') END
  WHERE id = p_inicio_id;

  -- Kilometraje del vehículo (solo si avanza)
  IF v_vehiculo_id IS NOT NULL THEN
    UPDATE tvehiculos SET km_actual = p_km_final, updated_at = now()
    WHERE id = v_vehiculo_id AND (km_actual IS NULL OR km_actual < p_km_final);
  END IF;
END;
$function$;

REVOKE ALL ON FUNCTION public.fn_registrar_fin_turno(uuid, numeric, text, text, text, text, timestamptz) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_registrar_fin_turno(uuid, numeric, text, text, text, text, timestamptz)
  TO authenticated, service_role;

-- ===== 4. Vigilancia en servidor =====
CREATE OR REPLACE FUNCTION public.fn_vigilar_jornadas_excedidas()
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  r record;
  v_gestor record;
  v_minutos integer;
  v_exceso text;
  v_hora_fin text;
  v_avisados integer := 0;
BEGIN
  FOR r IN
    SELECT it.id, it.empresa_id, it.personal_id, it.personal_nombre, it.vehiculo_matricula,
           it.fin_previsto, p.usuario_id
    FROM inicios_turno it
    JOIN tpersonal p ON p.id = it.personal_id
    WHERE it.fin_turno_at IS NULL
      AND it.fin_previsto IS NOT NULL
      AND it.aviso_exceso_at IS NULL
      AND it.created_at > now() - interval '36 hours'
      AND now() >= it.fin_previsto + make_interval(
            mins => COALESCE((fn_config_jornada_empresa(it.empresa_id) ->> 'aviso_coordinacion_min')::integer, 90))
  LOOP
    -- Traslado en curso → prolongación esperada: se revisa en la siguiente pasada
    CONTINUE WHEN EXISTS (
      SELECT 1 FROM traslados t
      WHERE t.estado IN ('en_origen', 'saliendo_origen', 'en_transito', 'en_destino')
        AND (t.id_conductor = r.personal_id OR r.personal_id = ANY (t.personal_asignado))
    );

    v_minutos := floor(extract(epoch FROM (now() - r.fin_previsto)) / 60)::integer;
    v_exceso := (v_minutos / 60) || ' h ' || lpad((v_minutos % 60)::text, 2, '0') || ' min';
    v_hora_fin := to_char(r.fin_previsto AT TIME ZONE 'Europe/Madrid', 'HH24:MI');

    IF r.usuario_id IS NOT NULL THEN
      INSERT INTO tnotificaciones (usuario_destino_id, tipo, titulo, mensaje, entidad_tipo, entidad_id, metadata)
      VALUES (
        r.usuario_id,
        'alerta',
        'Jornada sin cerrar',
        'Tu turno terminaba a las ' || v_hora_fin || ' y sigues con la jornada abierta (+' || v_exceso || '). '
          || 'Si ya has terminado, finaliza la jornada en Registro horario.',
        'inicio_turno',
        r.id::text,
        jsonb_build_object('origen', 'jornada_excedida', 'prioridad', 'importante', 'inicio_turno_id', r.id)
      );
    END IF;

    IF r.empresa_id IS NOT NULL THEN
      FOR v_gestor IN
        SELECT u.id FROM usuarios u
        WHERE u.activo = true
          AND u.rol IN ('admin', 'jefe_personal', 'jefe_trafico', 'coordinador')
          AND u.empresa_id = r.empresa_id
      LOOP
        INSERT INTO tnotificaciones (usuario_destino_id, tipo, titulo, mensaje, entidad_tipo, entidad_id, metadata)
        VALUES (
          v_gestor.id,
          'alerta',
          'Jornada sin cerrar',
          COALESCE(r.personal_nombre, 'Un trabajador')
            || COALESCE(' (' || r.vehiculo_matricula || ')', '')
            || ' sigue con la jornada abierta: su turno terminaba a las ' || v_hora_fin
            || ' (+' || v_exceso || ').',
          'inicio_turno',
          r.id::text,
          jsonb_build_object('origen', 'jornada_sin_cerrar', 'prioridad', 'importante',
                             'inicio_turno_id', r.id, 'personal_id', r.personal_id)
        );
      END LOOP;
    END IF;

    UPDATE inicios_turno SET aviso_exceso_at = now() WHERE id = r.id;
    v_avisados := v_avisados + 1;
  END LOOP;

  RETURN v_avisados;
END;
$function$;

REVOKE ALL ON FUNCTION public.fn_vigilar_jornadas_excedidas() FROM PUBLIC, anon, authenticated;

SELECT cron.unschedule('vigilar-jornadas-excedidas')
WHERE EXISTS (SELECT 1 FROM cron.job WHERE jobname = 'vigilar-jornadas-excedidas');

SELECT cron.schedule(
  'vigilar-jornadas-excedidas',
  '*/5 * * * *',
  $$SELECT public.fn_vigilar_jornadas_excedidas();$$
);
