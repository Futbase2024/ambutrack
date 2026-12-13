-- =====================================================================
-- Incidencias de servicio: editar desde coordinación y revertir decisiones
-- ---------------------------------------------------------------------
-- 1. Coordinación corrige motivo/nota de una incidencia pendiente (la
--    versión anterior se guarda en `actualizaciones`, como con el conductor).
-- 2. "Registrada por error" también para resueltas que no cambiaron el
--    traslado (continuar / localizado por el conductor).
-- 3. fn_resolver guarda una foto del traslado antes de cambiarlo
--    (`estado_previo`) y fn_revertir la restaura. Solo restaura los traslados
--    que siguen como los dejó la decisión; el resto se omite y se informa.
--    La incidencia vuelve a pendiente para decidir de nuevo.
-- =====================================================================

ALTER TABLE public.traslados_incidencias
  ADD COLUMN IF NOT EXISTS estado_previo jsonb;

COMMENT ON COLUMN public.traslados_incidencias.estado_previo IS
  'Foto de los traslados afectados antes de aplicar la resolución (para poder revertirla)';

-- ---------------------------------------------------------------------
-- 1. Coordinación edita una incidencia pendiente
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.fn_actualizar_incidencia_traslado_coordinacion(
  p_incidencia_id uuid,
  p_motivo_id uuid,
  p_nota text DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_inc public.traslados_incidencias%ROWTYPE;
  v_motivo public.tmotivos_incidencia_traslado%ROWTYPE;
  v_nota text := nullif(trim(coalesce(p_nota, '')), '');
  v_nombre text;
BEGIN
  PERFORM public.fn_exigir_misma_empresa('traslados_incidencias', p_incidencia_id);
  PERFORM public.fn_exigir_misma_empresa('tmotivos_incidencia_traslado', p_motivo_id);
  IF NOT public.fn_rol_en(ARRAY['admin', 'jefe_trafico', 'coordinador']) THEN
    RAISE EXCEPTION 'No tienes permiso para editar incidencias' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_inc FROM public.traslados_incidencias WHERE id = p_incidencia_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'La incidencia no existe' USING ERRCODE = 'P0002';
  END IF;
  IF v_inc.estado = 'resuelta' THEN
    RAISE EXCEPTION 'La incidencia ya está resuelta: no se puede editar' USING ERRCODE = '22023';
  END IF;

  SELECT * INTO v_motivo FROM public.tmotivos_incidencia_traslado WHERE id = p_motivo_id AND activo;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'El motivo seleccionado no está disponible' USING ERRCODE = 'P0002';
  END IF;
  IF v_motivo.requiere_nota AND v_nota IS NULL THEN
    RAISE EXCEPTION 'Este motivo requiere una nota' USING ERRCODE = '22023';
  END IF;

  IF v_motivo.id = v_inc.motivo_id AND v_nota IS NOT DISTINCT FROM v_inc.nota_conductor THEN
    RETURN;
  END IF;

  SELECT upper(trim(concat_ws(' ', nombre, apellidos))) INTO v_nombre
  FROM public.usuarios WHERE id = auth.uid();

  UPDATE public.traslados_incidencias SET
    actualizaciones = actualizaciones || jsonb_build_array(jsonb_build_object(
      'fecha', now(),
      'motivo_codigo_anterior', v_inc.motivo_codigo,
      'mensaje_anterior', v_inc.mensaje,
      'nota_anterior', v_inc.nota_conductor,
      'usuario_nombre', v_nombre,
      'por_coordinacion', true)),
    motivo_id = v_motivo.id,
    motivo_codigo = v_motivo.codigo,
    mensaje = v_motivo.mensaje,
    nota_conductor = left(v_nota, 1000)
  WHERE id = p_incidencia_id;
END;
$$;

REVOKE ALL ON FUNCTION public.fn_actualizar_incidencia_traslado_coordinacion(uuid, uuid, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_actualizar_incidencia_traslado_coordinacion(uuid, uuid, text) TO authenticated;

-- ---------------------------------------------------------------------
-- 2. "Registrada por error": pendientes o resueltas sin efecto en el traslado
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.fn_marcar_incidencia_traslado_error(
  p_incidencia_id uuid,
  p_motivo text DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_inc public.traslados_incidencias%ROWTYPE;
  v_motivo text := nullif(trim(coalesce(p_motivo, '')), '');
  v_nombre text;
  v_destino uuid;
BEGIN
  PERFORM public.fn_exigir_misma_empresa('traslados_incidencias', p_incidencia_id);
  IF NOT public.fn_rol_en(ARRAY['admin', 'jefe_trafico', 'coordinador']) THEN
    RAISE EXCEPTION 'No tienes permiso para gestionar incidencias' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_inc FROM public.traslados_incidencias WHERE id = p_incidencia_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'La incidencia no existe' USING ERRCODE = 'P0002';
  END IF;
  IF v_inc.estado = 'resuelta'
     AND coalesce(v_inc.resolucion, '') NOT IN ('continuar', 'localizado_por_conductor') THEN
    RAISE EXCEPTION 'Su decisión cambió el traslado: usa "Revertir decisión"' USING ERRCODE = '22023';
  END IF;

  SELECT upper(trim(concat_ws(' ', nombre, apellidos))) INTO v_nombre
  FROM public.usuarios WHERE id = auth.uid();

  UPDATE public.traslados_incidencias SET
    estado = 'resuelta',
    resolucion = 'error_registro',
    respuesta_coordinacion = v_motivo,
    respuestas = respuestas || jsonb_build_array(jsonb_build_object(
      'fecha', now(), 'resolucion', 'error_registro', 'mensaje', v_motivo,
      'usuario_id', auth.uid(), 'usuario_nombre', v_nombre)),
    atendida_por = coalesce(atendida_por, auth.uid()),
    fecha_atendida = coalesce(fecha_atendida, now()),
    resuelta_por = auth.uid(),
    resuelta_por_nombre = v_nombre,
    fecha_resolucion = now()
  WHERE id = p_incidencia_id;

  -- Solo se avisa si seguía pendiente (si ya estaba resuelta no cambia nada para el conductor)
  IF v_inc.origen = 'conductor' AND v_inc.estado <> 'resuelta' THEN
    SELECT p.usuario_id INTO v_destino FROM public.tpersonal p WHERE p.id = v_inc.reportado_por;
    IF v_destino IS NOT NULL THEN
      INSERT INTO public.tnotificaciones
        (usuario_destino_id, tipo, titulo, mensaje, entidad_tipo, entidad_id, leida, metadata)
      VALUES (
        v_destino, 'incidencia_traslado_respuesta', 'Incidencia cerrada por coordinación',
        left(coalesce('Coordinación: "' || v_motivo || '"' || E'\n', '')
             || public.fn_incidencia_traslado_resumen(v_inc.traslado_id), 1000),
        'traslado', v_inc.traslado_id::text, false,
        jsonb_build_object('incidencia_id', v_inc.id, 'traslado_id', v_inc.traslado_id,
                           'resolucion', 'error_registro')
      );
    END IF;
  END IF;
END;
$$;

-- ---------------------------------------------------------------------
-- 3a. fn_resolver: igual que antes + guarda la foto previa de los traslados
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.fn_resolver_incidencia_traslado(
  p_incidencia_id uuid,
  p_resolucion text,
  p_mensaje text DEFAULT NULL,
  p_incluir_vuelta boolean DEFAULT false,
  p_nueva_hora time DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_inc public.traslados_incidencias%ROWTYPE;
  v_tr public.traslados%ROWTYPE;
  v_ids uuid[];
  v_vueltas uuid[] := '{}';
  v_mensaje text := nullif(trim(coalesce(p_mensaje, '')), '');
  v_nombre text;
  v_titulo text;
  v_texto text;
  v_destino uuid;
  v_previo jsonb;
  v_cerrados text[] := ARRAY['finalizado', 'cancelado', 'anulado', 'no_realizado'];
BEGIN
  PERFORM public.fn_exigir_misma_empresa('traslados_incidencias', p_incidencia_id);
  IF NOT public.fn_rol_en(ARRAY['admin', 'jefe_trafico', 'coordinador']) THEN
    RAISE EXCEPTION 'No tienes permiso para gestionar incidencias' USING ERRCODE = '42501';
  END IF;

  IF p_resolucion NOT IN ('esperar', 'continuar', 'reprogramado', 'desasignado', 'anulado', 'no_realizado') THEN
    RAISE EXCEPTION 'Resolución no válida: %', p_resolucion USING ERRCODE = '22023';
  END IF;

  SELECT * INTO v_inc FROM public.traslados_incidencias WHERE id = p_incidencia_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'La incidencia no existe' USING ERRCODE = 'P0002';
  END IF;
  IF v_inc.estado = 'resuelta' THEN
    RAISE EXCEPTION 'La incidencia ya está resuelta' USING ERRCODE = '22023';
  END IF;

  SELECT * INTO v_tr FROM public.traslados WHERE id = v_inc.traslado_id FOR UPDATE;

  IF p_resolucion = 'esperar' AND v_mensaje IS NULL THEN
    RAISE EXCEPTION 'Indica al conductor cuánto debe esperar' USING ERRCODE = '22023';
  END IF;
  IF p_resolucion = 'reprogramado' AND p_nueva_hora IS NULL THEN
    RAISE EXCEPTION 'Indica la nueva hora' USING ERRCODE = '22023';
  END IF;
  IF p_resolucion IN ('reprogramado', 'desasignado', 'anulado', 'no_realizado')
     AND v_tr.estado = ANY (v_cerrados) THEN
    RAISE EXCEPTION 'El traslado ya está cerrado (%)', v_tr.estado USING ERRCODE = '22023';
  END IF;

  IF p_incluir_vuelta AND v_tr.tipo_traslado = 'ida' AND v_tr.id_servicio IS NOT NULL
     AND p_resolucion IN ('desasignado', 'anulado', 'no_realizado') THEN
    SELECT coalesce(array_agg(t.id), '{}') INTO v_vueltas
    FROM public.traslados t
    WHERE t.id_servicio = v_tr.id_servicio
      AND t.fecha = v_tr.fecha
      AND t.tipo_traslado = 'vuelta'
      AND t.id <> v_tr.id
      AND NOT (t.estado = ANY (v_cerrados));
  END IF;
  v_ids := ARRAY[v_tr.id] || v_vueltas;

  -- Foto previa para poder revertir
  SELECT coalesce(jsonb_agg(jsonb_build_object(
           'id', t.id, 'estado', t.estado, 'hora_programada', t.hora_programada,
           'id_conductor', t.id_conductor, 'id_vehiculo', t.id_vehiculo,
           'matricula_vehiculo', t.matricula_vehiculo,
           'motivo_cancelacion', t.motivo_cancelacion,
           'observaciones_cancelacion', t.observaciones_cancelacion,
           'usuario_cancelacion', t.usuario_cancelacion,
           'fecha_cancelacion', t.fecha_cancelacion,
           'fecha_no_realizado', t.fecha_no_realizado)), '[]'::jsonb)
  INTO v_previo
  FROM public.traslados t WHERE t.id = ANY (v_ids);

  SELECT upper(trim(concat_ws(' ', nombre, apellidos))) INTO v_nombre
  FROM public.usuarios WHERE id = auth.uid();

  PERFORM set_config('ambutrack.omitir_aviso_desadjudicado', 'on', true);

  CASE p_resolucion
    WHEN 'reprogramado' THEN
      UPDATE public.traslados SET hora_programada = p_nueva_hora WHERE id = v_tr.id;
    WHEN 'desasignado' THEN
      UPDATE public.traslados
      SET id_conductor = NULL, id_vehiculo = NULL, matricula_vehiculo = NULL, estado = 'pendiente'
      WHERE id = ANY (v_ids);
    WHEN 'anulado' THEN
      UPDATE public.traslados
      SET estado = 'cancelado',
          motivo_cancelacion = left('Incidencia: ' || v_inc.mensaje, 100),
          observaciones_cancelacion = v_mensaje,
          usuario_cancelacion = auth.uid()
      WHERE id = ANY (v_ids);
    WHEN 'no_realizado' THEN
      UPDATE public.traslados SET estado = 'no_realizado' WHERE id = v_tr.id;
      UPDATE public.traslados
      SET estado = 'cancelado',
          motivo_cancelacion = left('Ida no realizada: ' || v_inc.mensaje, 100),
          observaciones_cancelacion = v_mensaje,
          usuario_cancelacion = auth.uid()
      WHERE id = ANY (v_vueltas);
    ELSE
      NULL;
  END CASE;

  PERFORM set_config('ambutrack.omitir_aviso_desadjudicado', '', true);

  UPDATE public.traslados_incidencias SET
    estado = CASE WHEN p_resolucion = 'esperar' THEN 'atendida' ELSE 'resuelta' END,
    resolucion = p_resolucion,
    respuesta_coordinacion = v_mensaje,
    respuestas = respuestas || jsonb_build_array(jsonb_build_object(
      'fecha', now(), 'resolucion', p_resolucion, 'mensaje', v_mensaje,
      'usuario_id', auth.uid(), 'usuario_nombre', v_nombre,
      'nueva_hora', to_char(p_nueva_hora, 'HH24:MI'))),
    traslados_afectados = CASE
      WHEN p_resolucion IN ('esperar', 'continuar') THEN traslados_afectados
      ELSE v_ids END,
    estado_previo = CASE
      WHEN p_resolucion IN ('esperar', 'continuar') THEN estado_previo
      ELSE v_previo END,
    atendida_por = coalesce(atendida_por, auth.uid()),
    fecha_atendida = coalesce(fecha_atendida, now()),
    resuelta_por = CASE WHEN p_resolucion = 'esperar' THEN NULL ELSE auth.uid() END,
    resuelta_por_nombre = CASE WHEN p_resolucion = 'esperar' THEN NULL ELSE v_nombre END,
    fecha_resolucion = CASE WHEN p_resolucion = 'esperar' THEN NULL ELSE now() END
  WHERE id = p_incidencia_id;

  v_titulo := CASE p_resolucion
    WHEN 'esperar'      THEN 'Coordinación: espera en el origen'
    WHEN 'continuar'    THEN 'Coordinación: continúa el servicio'
    WHEN 'reprogramado' THEN 'Servicio reprogramado a las ' || to_char(p_nueva_hora, 'HH24:MI')
    WHEN 'desasignado'  THEN 'Servicio desasignado'
    WHEN 'anulado'      THEN 'Servicio anulado'
    ELSE 'Servicio marcado como no realizado'
  END;
  v_texto := coalesce('Coordinación: "' || v_mensaje || '"' || E'\n', '')
    || public.fn_incidencia_traslado_resumen(v_tr.id)
    || CASE WHEN cardinality(v_vueltas) > 0 THEN E'\nTambién afecta a la vuelta.' ELSE '' END;

  FOR v_destino IN
    SELECT DISTINCT p.usuario_id
    FROM public.tpersonal p
    WHERE p.id IN (v_inc.reportado_por, v_tr.id_conductor)
      AND p.usuario_id IS NOT NULL
  LOOP
    INSERT INTO public.tnotificaciones
      (usuario_destino_id, tipo, titulo, mensaje, entidad_tipo, entidad_id, leida, metadata)
    VALUES (
      v_destino, 'incidencia_traslado_respuesta', left(v_titulo, 120), left(v_texto, 1000),
      'traslado', v_tr.id::text, false,
      jsonb_build_object('incidencia_id', v_inc.id, 'traslado_id', v_tr.id,
                         'resolucion', p_resolucion, 'traslados_afectados', to_jsonb(v_ids))
    );
  END LOOP;
END;
$$;

-- ---------------------------------------------------------------------
-- 3b. Revertir la decisión: restaura la foto previa y reabre la incidencia
--     Devuelve {"restaurados": n, "omitidos": n}
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.fn_revertir_incidencia_traslado(
  p_incidencia_id uuid,
  p_motivo text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_inc public.traslados_incidencias%ROWTYPE;
  v_motivo text := nullif(trim(coalesce(p_motivo, '')), '');
  v_nombre text;
  v_foto jsonb;
  v_prev public.traslados%ROWTYPE;
  v_act public.traslados%ROWTYPE;
  v_sigue boolean;
  v_restaurados int := 0;
  v_omitidos int := 0;
  v_destino uuid;
BEGIN
  PERFORM public.fn_exigir_misma_empresa('traslados_incidencias', p_incidencia_id);
  IF NOT public.fn_rol_en(ARRAY['admin', 'jefe_trafico', 'coordinador']) THEN
    RAISE EXCEPTION 'No tienes permiso para gestionar incidencias' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_inc FROM public.traslados_incidencias WHERE id = p_incidencia_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'La incidencia no existe' USING ERRCODE = 'P0002';
  END IF;
  IF v_inc.estado <> 'resuelta'
     OR coalesce(v_inc.resolucion, '') NOT IN ('reprogramado', 'desasignado', 'anulado', 'no_realizado') THEN
    RAISE EXCEPTION 'Solo se pueden revertir decisiones que cambiaron el traslado' USING ERRCODE = '22023';
  END IF;
  IF v_inc.estado_previo IS NULL OR jsonb_array_length(v_inc.estado_previo) = 0 THEN
    RAISE EXCEPTION 'Esta incidencia se resolvió antes de poder revertirse. Corrige el traslado desde "Editar".'
      USING ERRCODE = '22023';
  END IF;
  IF EXISTS (SELECT 1 FROM public.traslados_incidencias
             WHERE traslado_id = v_inc.traslado_id AND estado <> 'resuelta' AND id <> v_inc.id) THEN
    RAISE EXCEPTION 'Ya hay otra incidencia pendiente en este traslado' USING ERRCODE = '23505';
  END IF;

  FOR v_foto IN SELECT * FROM jsonb_array_elements(v_inc.estado_previo)
  LOOP
    v_prev := jsonb_populate_record(NULL::public.traslados, v_foto);
    SELECT * INTO v_act FROM public.traslados WHERE id = v_prev.id FOR UPDATE;
    IF NOT FOUND THEN
      v_omitidos := v_omitidos + 1;
      CONTINUE;
    END IF;

    -- ¿Sigue como lo dejó la decisión? Si alguien lo cambió después, no se toca.
    v_sigue := CASE v_inc.resolucion
      WHEN 'anulado'      THEN v_act.estado = 'cancelado'
      WHEN 'no_realizado' THEN v_act.estado IN ('no_realizado', 'cancelado')
      WHEN 'desasignado'  THEN v_act.id_conductor IS NULL AND v_act.estado = 'pendiente'
      WHEN 'reprogramado' THEN v_act.estado NOT IN ('finalizado', 'cancelado', 'anulado', 'no_realizado')
      ELSE false
    END;
    IF NOT v_sigue THEN
      v_omitidos := v_omitidos + 1;
      CONTINUE;
    END IF;

    IF v_inc.resolucion = 'reprogramado' THEN
      UPDATE public.traslados SET hora_programada = v_prev.hora_programada WHERE id = v_prev.id;
    ELSIF v_inc.resolucion = 'desasignado' THEN
      UPDATE public.traslados SET
        id_conductor = v_prev.id_conductor,
        id_vehiculo = v_prev.id_vehiculo,
        matricula_vehiculo = v_prev.matricula_vehiculo,
        estado = v_prev.estado
      WHERE id = v_prev.id;
    ELSE
      UPDATE public.traslados SET
        estado = v_prev.estado,
        motivo_cancelacion = v_prev.motivo_cancelacion,
        observaciones_cancelacion = v_prev.observaciones_cancelacion,
        usuario_cancelacion = v_prev.usuario_cancelacion,
        fecha_cancelacion = v_prev.fecha_cancelacion,
        fecha_no_realizado = v_prev.fecha_no_realizado
      WHERE id = v_prev.id;
    END IF;
    v_restaurados := v_restaurados + 1;
  END LOOP;

  SELECT upper(trim(concat_ws(' ', nombre, apellidos))) INTO v_nombre
  FROM public.usuarios WHERE id = auth.uid();

  UPDATE public.traslados_incidencias SET
    estado = 'abierta',
    resolucion = NULL,
    respuesta_coordinacion = v_motivo,
    respuestas = respuestas || jsonb_build_array(jsonb_build_object(
      'fecha', now(), 'resolucion', 'revertida', 'mensaje', v_motivo,
      'usuario_id', auth.uid(), 'usuario_nombre', v_nombre,
      'restaurados', v_restaurados, 'omitidos', v_omitidos)),
    traslados_afectados = '{}',
    estado_previo = NULL,
    resuelta_por = NULL,
    resuelta_por_nombre = NULL,
    fecha_resolucion = NULL
  WHERE id = p_incidencia_id;

  -- Aviso al conductor que la reportó y al conductor actual del traslado
  IF v_restaurados > 0 THEN
    FOR v_destino IN
      SELECT DISTINCT p.usuario_id
      FROM public.tpersonal p
      WHERE p.usuario_id IS NOT NULL
        AND p.id IN (
          SELECT v_inc.reportado_por WHERE v_inc.origen = 'conductor'
          UNION SELECT t.id_conductor FROM public.traslados t WHERE t.id = v_inc.traslado_id)
    LOOP
      INSERT INTO public.tnotificaciones
        (usuario_destino_id, tipo, titulo, mensaje, entidad_tipo, entidad_id, leida, metadata)
      VALUES (
        v_destino, 'incidencia_traslado_respuesta', 'Coordinación ha revertido su decisión',
        left(coalesce('Coordinación: "' || v_motivo || '"' || E'\n', '')
             || public.fn_incidencia_traslado_resumen(v_inc.traslado_id), 1000),
        'traslado', v_inc.traslado_id::text, false,
        jsonb_build_object('incidencia_id', v_inc.id, 'traslado_id', v_inc.traslado_id,
                           'resolucion', 'revertida')
      );
    END LOOP;
  END IF;

  RETURN jsonb_build_object('restaurados', v_restaurados, 'omitidos', v_omitidos);
END;
$$;

REVOKE ALL ON FUNCTION public.fn_revertir_incidencia_traslado(uuid, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_revertir_incidencia_traslado(uuid, text) TO authenticated;
