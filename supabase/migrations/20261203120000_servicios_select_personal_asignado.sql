-- El personal de la ambulancia puede LEER la cabecera de los servicios de sus
-- traslados (hora de vuelta, observaciones, observaciones médicas...).
-- Mismo criterio que traslados_select: conductor o miembro de personal_asignado.
-- Solo lectura; la gestión sigue reservada a can_manage_servicios().

DROP POLICY IF EXISTS "Personal asignado can view servicios" ON public.servicios;

CREATE POLICY "Personal asignado can view servicios"
  ON public.servicios
  FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1
      FROM public.traslados t
      WHERE t.id_servicio = servicios.id
        AND (
          t.id_conductor = public.fn_mi_personal_id()
          OR public.fn_mi_personal_id() = ANY (t.personal_asignado)
        )
    )
  );
