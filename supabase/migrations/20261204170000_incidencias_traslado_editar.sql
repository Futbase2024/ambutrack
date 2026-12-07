-- =====================================================================
-- El conductor puede EDITAR su incidencia (cambiar mensaje y/o nota)
-- mientras no esté resuelta. Queda constancia: la versión anterior se
-- guarda en `actualizaciones` y coordinación recibe un aviso. La
-- incidencia vuelve a 'abierta' (pendiente de que coordinación la mire).
-- =====================================================================

ALTER TABLE public.traslados_incidencias
  ADD COLUMN IF NOT EXISTS actualizaciones jsonb NOT NULL DEFAULT '[]'::jsonb;

COMMENT ON COLUMN public.traslados_incidencias.actualizaciones IS
  'Ediciones del conductor: [{fecha, motivo_codigo_anterior, mensaje_anterior, nota_anterior}]';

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
  SELECT * INTO v_inc FROM public.traslados_incidencias WHERE id = p_incidencia_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'La incidencia no existe' USING ERRCODE = 'P0002';
  END IF;
  IF v_inc.estado = 'resuelta' THEN
    RAISE EXCEPTION 'Coordinación ya ha resuelto esta incidencia' USING ERRCODE = '22023';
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
    RETURN; -- sin cambios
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

REVOKE ALL ON FUNCTION public.fn_actualizar_incidencia_traslado_conductor(uuid, uuid, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_actualizar_incidencia_traslado_conductor(uuid, uuid, text) TO authenticated;
