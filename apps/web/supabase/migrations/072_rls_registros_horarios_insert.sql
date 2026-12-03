-- =============================================
-- RENDIMIENTO (auditoría 2026-12, punto 2.2): último solapamiento de políticas
--
-- registros_horarios tenía dos políticas INSERT permisivas para authenticated:
--   - "Personal puede crear sus propios registros" (TO public)
--   - "Admin y jefe personal pueden crear fichajes manuales" (TO authenticated)
-- La primera exige auth.uid(): anon nunca podía cumplirla, así que limitarla a
-- authenticated y fusionarlas con OR es equivalente.
-- =============================================
DROP POLICY IF EXISTS "Personal puede crear sus propios registros" ON public.registros_horarios;
DROP POLICY IF EXISTS "Admin y jefe personal pueden crear fichajes manuales" ON public.registros_horarios;

CREATE POLICY registros_horarios_insert ON public.registros_horarios
  AS PERMISSIVE FOR INSERT TO authenticated
  WITH CHECK (
    personal_id IN (SELECT tpersonal.id FROM public.tpersonal WHERE tpersonal.usuario_id = (SELECT auth.uid()))
    OR (es_manual = true AND public.fn_rol_en(ARRAY['admin', 'jefe_personal']))
  );
