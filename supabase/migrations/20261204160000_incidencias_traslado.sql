-- =====================================================================
-- Incidencias de servicio reportadas por el conductor
-- ---------------------------------------------------------------------
-- El conductor (móvil) elige un mensaje predefinido ("No contesta nadie en
-- domicilio...") y la incidencia llega a coordinación (web), que decide:
-- esperar, continuar, reprogramar, desasignar, anular o marcar no realizado.
-- El conductor NUNCA cambia el estado del traslado con una incidencia: solo
-- informa. Todo pasa por RPC (SECURITY DEFINER) para validar permisos,
-- rellenar datos automáticos y aplicar la resolución de forma atómica.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. Catálogo de mensajes predefinidos (tabla maestra)
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.tmotivos_incidencia_traslado (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  codigo        text NOT NULL UNIQUE,
  mensaje       text NOT NULL,
  requiere_nota boolean NOT NULL DEFAULT false,
  orden         smallint NOT NULL DEFAULT 0,
  activo        boolean NOT NULL DEFAULT true,
  created_at    timestamptz NOT NULL DEFAULT now(),
  updated_at    timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE public.tmotivos_incidencia_traslado IS
  'Mensajes predefinidos que el conductor puede enviar a coordinación al no poder realizar un servicio';

ALTER TABLE public.tmotivos_incidencia_traslado ENABLE ROW LEVEL SECURITY;

CREATE POLICY tmotivos_incidencia_traslado_select ON public.tmotivos_incidencia_traslado
  FOR SELECT TO authenticated USING (true);
CREATE POLICY tmotivos_incidencia_traslado_insert ON public.tmotivos_incidencia_traslado
  FOR INSERT TO authenticated
  WITH CHECK (public.fn_rol_en(ARRAY['admin', 'jefe_trafico', 'coordinador']));
CREATE POLICY tmotivos_incidencia_traslado_update ON public.tmotivos_incidencia_traslado
  FOR UPDATE TO authenticated
  USING (public.fn_rol_en(ARRAY['admin', 'jefe_trafico', 'coordinador']))
  WITH CHECK (public.fn_rol_en(ARRAY['admin', 'jefe_trafico', 'coordinador']));
CREATE POLICY tmotivos_incidencia_traslado_delete ON public.tmotivos_incidencia_traslado
  FOR DELETE TO authenticated
  USING (public.fn_rol_en(ARRAY['admin', 'jefe_trafico', 'coordinador']));

INSERT INTO public.tmotivos_incidencia_traslado (codigo, mensaje, requiere_nota, orden) VALUES
  ('no_contesta',          'No contesta nadie en domicilio ni al teléfono',            false, 1),
  ('sin_telefono',         'No tiene teléfono y no se le puede localizar',             false, 2),
  ('rechaza',              'El paciente rechaza el traslado',                          false, 3),
  ('ya_trasladado',        'El paciente ya ha sido trasladado por otros medios',       false, 4),
  ('direccion_incorrecta', 'La dirección es incorrecta o no se encuentra',             true,  5),
  ('no_preparado',         'El paciente no está preparado',                            false, 6),
  ('ingresado',            'El paciente está ingresado',                               false, 7),
  ('estado_clinico',       'El estado clínico no es apto para este tipo de traslado',  true,  8),
  ('otro',                 'Otro motivo',                                              true,  99)
ON CONFLICT (codigo) DO NOTHING;

-- ---------------------------------------------------------------------
-- 2. Incidencias
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.traslados_incidencias (
  id                     uuid PRIMARY KEY,
  traslado_id            uuid NOT NULL REFERENCES public.traslados(id) ON DELETE CASCADE,
  motivo_id              uuid REFERENCES public.tmotivos_incidencia_traslado(id) ON DELETE SET NULL,
  motivo_codigo          text NOT NULL,
  mensaje                text NOT NULL,
  nota_conductor         text,
  reportado_por          uuid NOT NULL REFERENCES public.tpersonal(id),
  reportado_por_nombre   text NOT NULL,
  ubicacion              jsonb,
  estado_traslado        text,
  fecha_reporte          timestamptz NOT NULL DEFAULT now(),
  estado                 text NOT NULL DEFAULT 'abierta'
                         CHECK (estado IN ('abierta', 'atendida', 'resuelta')),
  resolucion             text
                         CHECK (resolucion IN ('esperar', 'continuar', 'reprogramado', 'desasignado',
                                               'anulado', 'no_realizado', 'localizado_por_conductor')),
  respuesta_coordinacion text,
  respuestas             jsonb NOT NULL DEFAULT '[]'::jsonb,
  traslados_afectados    uuid[] NOT NULL DEFAULT '{}',
  atendida_por           uuid,
  fecha_atendida         timestamptz,
  resuelta_por           uuid,
  resuelta_por_nombre    text,
  fecha_resolucion       timestamptz,
  created_at             timestamptz NOT NULL DEFAULT now(),
  updated_at             timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE public.traslados_incidencias IS
  'Incidencias de servicio del conductor (no localizado, rechaza...) y su resolución por coordinación';
COMMENT ON COLUMN public.traslados_incidencias.respuestas IS
  'Historial de respuestas de coordinación: [{fecha, resolucion, mensaje, usuario_id, usuario_nombre}]';

-- Solo una incidencia sin resolver por traslado
CREATE UNIQUE INDEX IF NOT EXISTS ux_traslados_incidencias_abierta
  ON public.traslados_incidencias (traslado_id) WHERE estado <> 'resuelta';
CREATE INDEX IF NOT EXISTS ix_traslados_incidencias_estado
  ON public.traslados_incidencias (estado, fecha_reporte DESC);
CREATE INDEX IF NOT EXISTS ix_traslados_incidencias_traslado
  ON public.traslados_incidencias (traslado_id);
CREATE INDEX IF NOT EXISTS ix_traslados_incidencias_reportado_por
  ON public.traslados_incidencias (reportado_por);

ALTER TABLE public.traslados_incidencias ENABLE ROW LEVEL SECURITY;

-- Lectura: coordinación o el personal implicado. Escritura solo vía RPC.
CREATE POLICY traslados_incidencias_select ON public.traslados_incidencias
  FOR SELECT TO authenticated
  USING (
    public.fn_rol_en(ARRAY['admin', 'jefe_trafico', 'coordinador', 'administrativo', 'operador'])
    OR reportado_por = public.fn_mi_personal_id()
    OR EXISTS (
      SELECT 1 FROM public.traslados t
      WHERE t.id = traslado_id
        AND (t.id_conductor = public.fn_mi_personal_id()
             OR public.fn_mi_personal_id() = ANY (t.personal_asignado))
    )
  );

CREATE OR REPLACE FUNCTION public.fn_traslados_incidencias_updated_at()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = public, pg_temp
AS $$
BEGIN
  NEW.updated_at := now();
  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_traslados_incidencias_updated_at
  BEFORE UPDATE ON public.traslados_incidencias
  FOR EACH ROW EXECUTE FUNCTION public.fn_traslados_incidencias_updated_at();

ALTER PUBLICATION supabase_realtime ADD TABLE public.traslados_incidencias;

-- ---------------------------------------------------------------------
-- 3. Nuevos tipos de notificación
-- ---------------------------------------------------------------------
ALTER TABLE public.tnotificaciones DROP CONSTRAINT IF EXISTS tnotificaciones_tipo_check;
ALTER TABLE public.tnotificaciones ADD CONSTRAINT tnotificaciones_tipo_check CHECK (tipo = ANY (ARRAY[
  'vacacion_solicitada', 'vacacion_aprobada', 'vacacion_rechazada',
  'ausencia_solicitada', 'ausencia_aprobada', 'ausencia_rechazada',
  'cambio_turno', 'alerta', 'info',
  'traslado_asignado', 'traslado_desadjudicado', 'traslado_iniciado',
  'traslado_finalizado', 'traslado_cancelado',
  'checklist_pendiente',
  'incidencia_vehiculo_reportada', 'incidencia_vehiculo_actualizada',
  'inicio_turno_pendiente', 'inicio_turno_aprobado', 'inicio_turno_rechazado',
  'vestuario_solicitado', 'vestuario_aprobado', 'vestuario_rechazado', 'vestuario_entregado',
  'incidencia_traslado_reportada', 'incidencia_traslado_respuesta', 'incidencia_traslado_actualizada'
]::text[]));

-- ---------------------------------------------------------------------
-- 4. Helpers internos
-- ---------------------------------------------------------------------
-- Texto corto "PACIENTE · Ida 10:00" para los avisos
CREATE OR REPLACE FUNCTION public.fn_incidencia_traslado_resumen(p_traslado_id uuid)
RETURNS text
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
  SELECT coalesce(upper(concat_ws(' ', p.nombre, p.primer_apellido, p.segundo_apellido)), 'PACIENTE')
         || ' · ' || initcap(coalesce(t.tipo_traslado, ''))
         || coalesce(' ' || to_char(t.hora_programada, 'HH24:MI'), '')
  FROM public.traslados t
  LEFT JOIN public.pacientes p ON p.id = t.id_paciente
  WHERE t.id = p_traslado_id
$$;

-- Aviso a todos los usuarios de coordinación (misma empresa si se conoce)
CREATE OR REPLACE FUNCTION public.fn_incidencia_traslado_avisar_coordinacion(
  p_incidencia_id uuid,
  p_tipo text,
  p_titulo text,
  p_mensaje text,
  p_empresa_id uuid
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_inc public.traslados_incidencias%ROWTYPE;
  v_destino record;
BEGIN
  SELECT * INTO v_inc FROM public.traslados_incidencias WHERE id = p_incidencia_id;
  FOR v_destino IN
    SELECT u.id FROM public.usuarios u
    WHERE u.activo = true
      AND u.rol IN ('admin', 'jefe_trafico', 'coordinador')
      AND (p_empresa_id IS NULL OR u.empresa_id IS NULL OR u.empresa_id = p_empresa_id)
  LOOP
    INSERT INTO public.tnotificaciones
      (usuario_destino_id, tipo, titulo, mensaje, entidad_tipo, entidad_id, leida, metadata)
    VALUES (
      v_destino.id, p_tipo, left(p_titulo, 120), left(p_mensaje, 1000),
      'traslado', v_inc.traslado_id::text, false,
      jsonb_build_object('incidencia_id', v_inc.id, 'traslado_id', v_inc.traslado_id,
                         'motivo_codigo', v_inc.motivo_codigo)
    );
  END LOOP;
END;
$$;

REVOKE ALL ON FUNCTION public.fn_incidencia_traslado_resumen(uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.fn_incidencia_traslado_avisar_coordinacion(uuid, text, text, text, uuid)
  FROM PUBLIC, anon, authenticated;

-- ---------------------------------------------------------------------
-- 5. RPC: el conductor reporta una incidencia
--    p_id lo genera el móvil: si se reenvía desde la cola offline, no duplica.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.fn_reportar_incidencia_traslado(
  p_id uuid,
  p_traslado_id uuid,
  p_motivo_id uuid,
  p_nota text DEFAULT NULL,
  p_ubicacion jsonb DEFAULT NULL,
  p_fecha_reporte timestamptz DEFAULT NULL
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
  v_empresa uuid;
  v_nota text := nullif(trim(coalesce(p_nota, '')), '');
BEGIN
  IF v_personal IS NULL THEN
    RAISE EXCEPTION 'Tu usuario no está vinculado a ningún trabajador' USING ERRCODE = '42501';
  END IF;

  -- Reintento de la cola offline: ya registrada
  IF EXISTS (SELECT 1 FROM public.traslados_incidencias WHERE id = p_id) THEN
    RETURN p_id;
  END IF;

  SELECT * INTO v_tr FROM public.traslados WHERE id = p_traslado_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'El traslado no existe' USING ERRCODE = 'P0002';
  END IF;

  IF NOT (v_tr.id_conductor = v_personal OR v_personal = ANY (coalesce(v_tr.personal_asignado, '{}'))) THEN
    RAISE EXCEPTION 'Este traslado no está asignado a ti' USING ERRCODE = '42501';
  END IF;

  IF v_tr.estado IN ('finalizado', 'cancelado', 'anulado', 'no_realizado') THEN
    RAISE EXCEPTION 'El traslado ya está cerrado' USING ERRCODE = '22023';
  END IF;

  SELECT * INTO v_motivo FROM public.tmotivos_incidencia_traslado WHERE id = p_motivo_id AND activo;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'El motivo seleccionado no está disponible' USING ERRCODE = 'P0002';
  END IF;

  IF v_motivo.requiere_nota AND v_nota IS NULL THEN
    RAISE EXCEPTION 'Este motivo requiere que escribas una nota' USING ERRCODE = '22023';
  END IF;

  IF EXISTS (SELECT 1 FROM public.traslados_incidencias
             WHERE traslado_id = p_traslado_id AND estado <> 'resuelta') THEN
    RAISE EXCEPTION 'Ya hay una incidencia pendiente para este traslado' USING ERRCODE = '23505';
  END IF;

  SELECT upper(trim(concat_ws(' ', nombre, apellidos))), empresa_id
  INTO v_nombre, v_empresa
  FROM public.tpersonal WHERE id = v_personal;

  INSERT INTO public.traslados_incidencias (
    id, traslado_id, motivo_id, motivo_codigo, mensaje, nota_conductor,
    reportado_por, reportado_por_nombre, ubicacion, estado_traslado, fecha_reporte
  ) VALUES (
    p_id, p_traslado_id, v_motivo.id, v_motivo.codigo, v_motivo.mensaje, left(v_nota, 1000),
    v_personal, coalesce(v_nombre, 'CONDUCTOR'), p_ubicacion, v_tr.estado,
    least(coalesce(p_fecha_reporte, now()), now())
  );

  PERFORM public.fn_incidencia_traslado_avisar_coordinacion(
    p_id,
    'incidencia_traslado_reportada',
    'Incidencia en servicio' || coalesce(' · ' || v_tr.matricula_vehiculo, ''),
    coalesce(v_nombre, 'El conductor') || ' — ' || public.fn_incidencia_traslado_resumen(p_traslado_id)
      || E'\n"' || v_motivo.mensaje || '"' || coalesce(E'\nNota: ' || v_nota, ''),
    v_empresa
  );

  RETURN p_id;
END;
$$;

REVOKE ALL ON FUNCTION public.fn_reportar_incidencia_traslado(uuid, uuid, uuid, text, jsonb, timestamptz)
  FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_reportar_incidencia_traslado(uuid, uuid, uuid, text, jsonb, timestamptz)
  TO authenticated;

-- ---------------------------------------------------------------------
-- 6. RPC: el conductor cierra la incidencia ("Paciente localizado")
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.fn_cerrar_incidencia_traslado_conductor(p_incidencia_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_personal uuid := public.fn_mi_personal_id();
  v_inc public.traslados_incidencias%ROWTYPE;
  v_tr public.traslados%ROWTYPE;
  v_nombre text;
  v_empresa uuid;
BEGIN
  SELECT * INTO v_inc FROM public.traslados_incidencias WHERE id = p_incidencia_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'La incidencia no existe' USING ERRCODE = 'P0002';
  END IF;
  IF v_inc.estado = 'resuelta' THEN
    RETURN; -- ya resuelta (p. ej. coordinación respondió antes): nada que hacer
  END IF;

  SELECT * INTO v_tr FROM public.traslados WHERE id = v_inc.traslado_id;
  IF v_personal IS NULL OR NOT (
       v_inc.reportado_por = v_personal
       OR v_tr.id_conductor = v_personal
       OR v_personal = ANY (coalesce(v_tr.personal_asignado, '{}'))) THEN
    RAISE EXCEPTION 'No puedes cerrar esta incidencia' USING ERRCODE = '42501';
  END IF;

  SELECT upper(trim(concat_ws(' ', nombre, apellidos))), empresa_id
  INTO v_nombre, v_empresa
  FROM public.tpersonal WHERE id = v_personal;

  UPDATE public.traslados_incidencias SET
    estado = 'resuelta',
    resolucion = 'localizado_por_conductor',
    resuelta_por = auth.uid(),
    resuelta_por_nombre = v_nombre,
    fecha_resolucion = now()
  WHERE id = p_incidencia_id;

  PERFORM public.fn_incidencia_traslado_avisar_coordinacion(
    p_incidencia_id,
    'incidencia_traslado_actualizada',
    'Incidencia cerrada por el conductor',
    coalesce(v_nombre, 'El conductor') || ' ha localizado al paciente y continúa el servicio — '
      || public.fn_incidencia_traslado_resumen(v_inc.traslado_id),
    v_empresa
  );
END;
$$;

REVOKE ALL ON FUNCTION public.fn_cerrar_incidencia_traslado_conductor(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_cerrar_incidencia_traslado_conductor(uuid) TO authenticated;

-- ---------------------------------------------------------------------
-- 7. Evitar doble aviso al conductor al desasignar desde una incidencia
--    (la RPC ya le envía la respuesta de coordinación)
-- ---------------------------------------------------------------------
DROP TRIGGER IF EXISTS trigger_notificar_traslado_desadjudicado ON public.traslados;
CREATE TRIGGER trigger_notificar_traslado_desadjudicado
  AFTER UPDATE OF id_conductor, personal_asignado ON public.traslados
  FOR EACH ROW
  WHEN (
    ((old.id_conductor IS NOT NULL AND new.id_conductor IS NULL)
      OR (old.personal_asignado IS DISTINCT FROM new.personal_asignado))
    AND coalesce(current_setting('ambutrack.omitir_aviso_desadjudicado', true), '') <> 'on'
  )
  EXECUTE FUNCTION public.notificar_traslado_desadjudicado();

-- ---------------------------------------------------------------------
-- 8. RPC: coordinación resuelve la incidencia (atómica)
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
  v_cerrados text[] := ARRAY['finalizado', 'cancelado', 'anulado', 'no_realizado'];
BEGIN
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

  -- Vuelta del mismo servicio y día (solo si la incidencia es de la ida)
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

  SELECT upper(trim(concat_ws(' ', nombre, apellidos))) INTO v_nombre
  FROM public.usuarios WHERE id = auth.uid();

  -- El conductor recibe UN solo aviso (el de esta RPC)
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
      NULL; -- esperar / continuar: no tocan el traslado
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
    atendida_por = coalesce(atendida_por, auth.uid()),
    fecha_atendida = coalesce(fecha_atendida, now()),
    resuelta_por = CASE WHEN p_resolucion = 'esperar' THEN NULL ELSE auth.uid() END,
    resuelta_por_nombre = CASE WHEN p_resolucion = 'esperar' THEN NULL ELSE v_nombre END,
    fecha_resolucion = CASE WHEN p_resolucion = 'esperar' THEN NULL ELSE now() END
  WHERE id = p_incidencia_id;

  -- Aviso al conductor que reportó (y al conductor asignado si es otro)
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

REVOKE ALL ON FUNCTION public.fn_resolver_incidencia_traslado(uuid, text, text, boolean, time) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_resolver_incidencia_traslado(uuid, text, text, boolean, time) TO authenticated;
