-- =====================================================================
-- Incidencias de servicio: registro desde coordinación y "registrada por error"
-- ---------------------------------------------------------------------
-- 1. Coordinación puede registrar una incidencia (p. ej. aviso telefónico
--    del hospital) con los mismos mensajes predefinidos. Queda con
--    origen = 'coordinacion' y se gestiona después con la RPC de resolver.
-- 2. Una incidencia pendiente puede cerrarse como "registrada por error":
--    no se borra (trazabilidad) y no toca el traslado.
-- reportado_por sigue siendo NOT NULL (la app móvil publicada lo espera):
-- el usuario de coordinación debe estar vinculado a un trabajador.
-- =====================================================================

ALTER TABLE public.traslados_incidencias
  ADD COLUMN IF NOT EXISTS origen text NOT NULL DEFAULT 'conductor';

ALTER TABLE public.traslados_incidencias DROP CONSTRAINT IF EXISTS traslados_incidencias_origen_check;
ALTER TABLE public.traslados_incidencias ADD CONSTRAINT traslados_incidencias_origen_check
  CHECK (origen IN ('conductor', 'coordinacion'));

COMMENT ON COLUMN public.traslados_incidencias.origen IS
  'Quién registró la incidencia: conductor (app móvil) o coordinación (web)';

ALTER TABLE public.traslados_incidencias DROP CONSTRAINT IF EXISTS traslados_incidencias_resolucion_check;
ALTER TABLE public.traslados_incidencias ADD CONSTRAINT traslados_incidencias_resolucion_check
  CHECK (resolucion IN ('esperar', 'continuar', 'reprogramado', 'desasignado', 'anulado',
                        'no_realizado', 'localizado_por_conductor', 'error_registro'));

-- ---------------------------------------------------------------------
-- RPC: coordinación registra una incidencia
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.fn_registrar_incidencia_traslado_coordinacion(
  p_id uuid,
  p_traslado_id uuid,
  p_motivo_id uuid,
  p_nota text DEFAULT NULL
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_personal uuid := public.fn_mi_personal_id();
  v_tr public.traslados%ROWTYPE;
  v_motivo public.tmotivos_incidencia_traslado%ROWTYPE;
  v_nombre text;
  v_nota text := nullif(trim(coalesce(p_nota, '')), '');
BEGIN
  PERFORM public.fn_exigir_misma_empresa('traslados', p_traslado_id);
  PERFORM public.fn_exigir_misma_empresa('tmotivos_incidencia_traslado', p_motivo_id);

  IF NOT public.fn_rol_en(ARRAY['admin', 'jefe_trafico', 'coordinador']) THEN
    RAISE EXCEPTION 'No tienes permiso para registrar incidencias' USING ERRCODE = '42501';
  END IF;
  IF v_personal IS NULL THEN
    RAISE EXCEPTION 'Tu usuario no está vinculado a ningún trabajador. Vincúlalo desde su ficha de personal.'
      USING ERRCODE = '42501';
  END IF;

  IF EXISTS (SELECT 1 FROM public.traslados_incidencias WHERE id = p_id) THEN
    RETURN p_id;
  END IF;

  SELECT * INTO v_tr FROM public.traslados WHERE id = p_traslado_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'El traslado no existe' USING ERRCODE = 'P0002';
  END IF;
  IF v_tr.estado IN ('finalizado', 'cancelado', 'anulado', 'no_realizado') THEN
    RAISE EXCEPTION 'El traslado ya está cerrado' USING ERRCODE = '22023';
  END IF;

  SELECT * INTO v_motivo FROM public.tmotivos_incidencia_traslado WHERE id = p_motivo_id AND activo;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'El motivo seleccionado no está disponible' USING ERRCODE = 'P0002';
  END IF;
  IF v_motivo.requiere_nota AND v_nota IS NULL THEN
    RAISE EXCEPTION 'Este motivo requiere una nota' USING ERRCODE = '22023';
  END IF;

  IF EXISTS (SELECT 1 FROM public.traslados_incidencias
             WHERE traslado_id = p_traslado_id AND estado <> 'resuelta') THEN
    RAISE EXCEPTION 'Ya hay una incidencia pendiente para este traslado' USING ERRCODE = '23505';
  END IF;

  SELECT upper(trim(concat_ws(' ', nombre, apellidos))) INTO v_nombre
  FROM public.tpersonal WHERE id = v_personal;

  INSERT INTO public.traslados_incidencias (
    id, traslado_id, motivo_id, motivo_codigo, mensaje, nota_conductor,
    reportado_por, reportado_por_nombre, estado_traslado, fecha_reporte, origen
  ) VALUES (
    p_id, p_traslado_id, v_motivo.id, v_motivo.codigo, v_motivo.mensaje, left(v_nota, 1000),
    v_personal, coalesce(v_nombre, 'COORDINACIÓN'), v_tr.estado, now(), 'coordinacion'
  );

  RETURN p_id;
END;
$$;

REVOKE ALL ON FUNCTION public.fn_registrar_incidencia_traslado_coordinacion(uuid, uuid, uuid, text)
  FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_registrar_incidencia_traslado_coordinacion(uuid, uuid, uuid, text)
  TO authenticated;

-- ---------------------------------------------------------------------
-- RPC: coordinación cierra una incidencia pendiente como registrada por error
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
  IF v_inc.estado = 'resuelta' THEN
    RAISE EXCEPTION 'La incidencia ya está resuelta: su decisión ya se aplicó al traslado' USING ERRCODE = '22023';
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

  -- Si la reportó un conductor, se le avisa de que se ha cerrado
  IF v_inc.origen = 'conductor' THEN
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

REVOKE ALL ON FUNCTION public.fn_marcar_incidencia_traslado_error(uuid, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_marcar_incidencia_traslado_error(uuid, text) TO authenticated;

-- ---------------------------------------------------------------------
-- El conductor no puede reescribir una incidencia registrada por coordinación
-- (sí puede cerrarla con "paciente localizado"). Resto idéntico al actual.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.fn_actualizar_incidencia_traslado_conductor(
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
  v_personal uuid := public.fn_mi_personal_id();
  v_inc public.traslados_incidencias%ROWTYPE;
  v_tr public.traslados%ROWTYPE;
  v_motivo public.tmotivos_incidencia_traslado%ROWTYPE;
  v_nota text := nullif(trim(coalesce(p_nota, '')), '');
  v_nombre text;
  v_empresa uuid;
BEGIN
  PERFORM public.fn_exigir_misma_empresa('traslados_incidencias', p_incidencia_id);
  PERFORM public.fn_exigir_misma_empresa('tmotivos_incidencia_traslado', p_motivo_id);
  SELECT * INTO v_inc FROM public.traslados_incidencias WHERE id = p_incidencia_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'La incidencia no existe' USING ERRCODE = 'P0002';
  END IF;
  IF v_inc.estado = 'resuelta' THEN
    RAISE EXCEPTION 'Coordinación ya ha resuelto esta incidencia' USING ERRCODE = '22023';
  END IF;
  IF v_inc.origen = 'coordinacion' THEN
    RAISE EXCEPTION 'Esta incidencia la registró coordinación: no se puede editar desde la app'
      USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_tr FROM public.traslados WHERE id = v_inc.traslado_id;
  IF v_personal IS NULL OR NOT (
       v_inc.reportado_por = v_personal
       OR v_tr.id_conductor = v_personal
       OR v_personal = ANY (coalesce(v_tr.personal_asignado, '{}'))) THEN
    RAISE EXCEPTION 'No puedes editar esta incidencia' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_motivo FROM public.tmotivos_incidencia_traslado WHERE id = p_motivo_id AND activo;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'El motivo seleccionado no está disponible' USING ERRCODE = 'P0002';
  END IF;
  IF v_motivo.requiere_nota AND v_nota IS NULL THEN
    RAISE EXCEPTION 'Este motivo requiere que escribas una nota' USING ERRCODE = '22023';
  END IF;

  IF v_motivo.id = v_inc.motivo_id AND v_nota IS NOT DISTINCT FROM v_inc.nota_conductor THEN
    RETURN;
  END IF;

  SELECT upper(trim(concat_ws(' ', nombre, apellidos))), empresa_id
  INTO v_nombre, v_empresa
  FROM public.tpersonal WHERE id = v_personal;

  UPDATE public.traslados_incidencias SET
    actualizaciones = actualizaciones || jsonb_build_array(jsonb_build_object(
      'fecha', now(),
      'motivo_codigo_anterior', v_inc.motivo_codigo,
      'mensaje_anterior', v_inc.mensaje,
      'nota_anterior', v_inc.nota_conductor,
      'usuario_nombre', v_nombre)),
    motivo_id = v_motivo.id,
    motivo_codigo = v_motivo.codigo,
    mensaje = v_motivo.mensaje,
    nota_conductor = left(v_nota, 1000),
    estado = 'abierta'
  WHERE id = p_incidencia_id;

  PERFORM public.fn_incidencia_traslado_avisar_coordinacion(
    p_incidencia_id,
    'incidencia_traslado_actualizada',
    'Incidencia actualizada por el conductor',
    coalesce(v_nombre, 'El conductor') || ' — ' || public.fn_incidencia_traslado_resumen(v_inc.traslado_id)
      || E'\n"' || v_motivo.mensaje || '"' || coalesce(E'\nNota: ' || v_nota, ''),
    v_empresa
  );
END;
$$;
