-- Revisión por coordinación de la hora de salida declarada (olvido de fichaje).
-- La hora exacta del cierre (fin_turno_at) no se toca nunca; la declarada queda
-- pendiente hasta que coordinación la acepta o la rechaza. Si se rechaza, la
-- salida que cuenta es la del cierre y se recalcula el exceso de jornada.

ALTER TABLE public.inicios_turno
  ADD COLUMN IF NOT EXISTS salida_estado text
    CHECK (salida_estado IN ('pendiente', 'aceptada', 'rechazada')),
  ADD COLUMN IF NOT EXISTS salida_revisada_por uuid REFERENCES public.usuarios(id),
  ADD COLUMN IF NOT EXISTS salida_revisada_at timestamptz,
  ADD COLUMN IF NOT EXISTS salida_motivo_rechazo text;

COMMENT ON COLUMN public.inicios_turno.salida_estado IS
  'Revisión de hora_salida_declarada: pendiente / aceptada / rechazada (null si no se declaró)';

UPDATE public.inicios_turno
   SET salida_estado = 'pendiente'
 WHERE hora_salida_declarada IS NOT NULL AND salida_estado IS NULL;

CREATE INDEX IF NOT EXISTS idx_inicios_turno_salida_pendiente
  ON public.inicios_turno (empresa_id) WHERE salida_estado = 'pendiente';

-- Nuevos tipos de notificación
ALTER TABLE public.tnotificaciones DROP CONSTRAINT IF EXISTS tnotificaciones_tipo_check;
ALTER TABLE public.tnotificaciones ADD CONSTRAINT tnotificaciones_tipo_check CHECK (tipo = ANY (ARRAY[
  'vacacion_solicitada', 'vacacion_aprobada', 'vacacion_rechazada',
  'ausencia_solicitada', 'ausencia_aprobada', 'ausencia_rechazada',
  'cambio_turno', 'alerta', 'info',
  'traslado_asignado', 'traslado_desadjudicado', 'traslado_iniciado', 'traslado_finalizado', 'traslado_cancelado',
  'checklist_pendiente', 'incidencia_vehiculo_reportada', 'incidencia_vehiculo_actualizada',
  'inicio_turno_pendiente', 'inicio_turno_aprobado', 'inicio_turno_rechazado',
  'vestuario_solicitado', 'vestuario_aprobado', 'vestuario_rechazado', 'vestuario_entregado',
  'incidencia_traslado_reportada', 'incidencia_traslado_respuesta', 'incidencia_traslado_actualizada',
  'reposicion_solicitada', 'reposicion_resuelta',
  'salida_declarada_pendiente', 'salida_declarada_aceptada', 'salida_declarada_rechazada'
]::text[]));

-- Cierre de turno: la salida declarada queda pendiente y se avisa a coordinación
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
  v_empresa uuid;
  v_nombre text;
  v_salida timestamptz;
  v_motivo text := NULLIF(btrim(p_motivo_exceso), '');
  v_gestor record;
BEGIN
  SELECT it.km_inicial, it.vehiculo_id, it.fin_previsto, it.created_at, it.empresa_id, it.personal_nombre
    INTO v_km_inicial, v_vehiculo_id, v_fin_previsto, v_creado, v_empresa, v_nombre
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
      salida_estado = CASE WHEN p_hora_salida_declarada IS NULL THEN NULL ELSE 'pendiente' END,
      salida_revisada_por = NULL,
      salida_revisada_at = NULL,
      salida_motivo_rechazo = NULL,
      minutos_exceso = CASE
        WHEN v_fin_previsto IS NULL THEN NULL
        ELSE GREATEST(0, floor(extract(epoch FROM (v_salida - v_fin_previsto)) / 60))::integer
      END,
      motivo_exceso = v_motivo,
      motivo_exceso_detalle = CASE WHEN v_motivo IS NULL THEN NULL
                                   ELSE NULLIF(btrim(p_motivo_exceso_detalle), '') END
  WHERE id = p_inicio_id;

  IF v_vehiculo_id IS NOT NULL THEN
    UPDATE tvehiculos SET km_actual = p_km_final, updated_at = now()
    WHERE id = v_vehiculo_id AND (km_actual IS NULL OR km_actual < p_km_final);
  END IF;

  IF p_hora_salida_declarada IS NOT NULL THEN
    FOR v_gestor IN
      SELECT u.id FROM usuarios u
      WHERE u.activo = true
        AND public.fn_usuario_tiene_rol(u.id, ARRAY['admin', 'jefe_personal', 'coordinador'])
        AND u.empresa_id = v_empresa
    LOOP
      INSERT INTO tnotificaciones (usuario_destino_id, tipo, titulo, mensaje, entidad_tipo, entidad_id, leida, metadata)
      VALUES (
        v_gestor.id,
        'salida_declarada_pendiente',
        'Salida declarada por revisar',
        coalesce(v_nombre, 'Un trabajador') || ' olvidó fichar la salida y declara las '
          || to_char(p_hora_salida_declarada AT TIME ZONE 'Europe/Madrid', 'HH24:MI')
          || ' (cerró el turno a las ' || to_char(now() AT TIME ZONE 'Europe/Madrid', 'HH24:MI') || ').',
        'inicio_turno',
        p_inicio_id::text,
        false,
        jsonb_build_object('inicio_turno_id', p_inicio_id)
      );
    END LOOP;
  END IF;
END;
$function$;

-- Coordinación acepta o rechaza la salida declarada
CREATE OR REPLACE FUNCTION public.fn_revisar_salida_declarada(
  p_inicio_id uuid,
  p_aceptar boolean,
  p_motivo text DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
DECLARE
  v_it inicios_turno%ROWTYPE;
  v_usuario_trabajador uuid;
  v_motivo text := NULLIF(btrim(p_motivo), '');
  v_salida timestamptz;
BEGIN
  IF NOT fn_rol_en(ARRAY['admin', 'jefe_personal', 'coordinador']) THEN
    RAISE EXCEPTION 'Solo coordinación puede revisar salidas declaradas' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_it FROM inicios_turno
   WHERE id = p_inicio_id AND empresa_id = fn_mi_empresa_id()
   FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Cierre de turno no encontrado' USING ERRCODE = 'P0002';
  END IF;

  IF v_it.hora_salida_declarada IS NULL OR v_it.salida_estado IS DISTINCT FROM 'pendiente' THEN
    RAISE EXCEPTION 'Esta salida declarada no está pendiente de revisión' USING ERRCODE = '22023';
  END IF;

  IF NOT p_aceptar AND v_motivo IS NULL THEN
    RAISE EXCEPTION 'Indica el motivo del rechazo' USING ERRCODE = '22023';
  END IF;

  v_salida := CASE WHEN p_aceptar THEN v_it.hora_salida_declarada ELSE v_it.fin_turno_at END;

  UPDATE inicios_turno
     SET salida_estado = CASE WHEN p_aceptar THEN 'aceptada' ELSE 'rechazada' END,
         salida_revisada_por = auth.uid(),
         salida_revisada_at = now(),
         salida_motivo_rechazo = CASE WHEN p_aceptar THEN NULL ELSE v_motivo END,
         minutos_exceso = CASE
           WHEN v_it.fin_previsto IS NULL OR v_salida IS NULL THEN minutos_exceso
           ELSE GREATEST(0, floor(extract(epoch FROM (v_salida - v_it.fin_previsto)) / 60))::integer
         END,
         updated_at = now()
   WHERE id = p_inicio_id;

  SELECT p.usuario_id INTO v_usuario_trabajador FROM tpersonal p WHERE p.id = v_it.personal_id;

  IF v_usuario_trabajador IS NOT NULL THEN
    INSERT INTO tnotificaciones (usuario_destino_id, tipo, titulo, mensaje, entidad_tipo, entidad_id, leida, metadata)
    VALUES (
      v_usuario_trabajador,
      CASE WHEN p_aceptar THEN 'salida_declarada_aceptada' ELSE 'salida_declarada_rechazada' END,
      CASE WHEN p_aceptar THEN 'Salida declarada aceptada' ELSE 'Salida declarada rechazada' END,
      CASE WHEN p_aceptar
        THEN 'Coordinación ha aceptado tu salida de las '
             || to_char(v_it.hora_salida_declarada AT TIME ZONE 'Europe/Madrid', 'HH24:MI') || '.'
        ELSE 'Coordinación ha rechazado tu salida de las '
             || to_char(v_it.hora_salida_declarada AT TIME ZONE 'Europe/Madrid', 'HH24:MI')
             || '. Cuenta la hora del cierre ('
             || to_char(v_it.fin_turno_at AT TIME ZONE 'Europe/Madrid', 'HH24:MI') || '). Motivo: ' || v_motivo
      END,
      'inicio_turno',
      p_inicio_id::text,
      false,
      jsonb_build_object('inicio_turno_id', p_inicio_id)
    );
  END IF;
END;
$function$;

REVOKE ALL ON FUNCTION public.fn_revisar_salida_declarada(uuid, boolean, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_revisar_salida_declarada(uuid, boolean, text) TO authenticated;
