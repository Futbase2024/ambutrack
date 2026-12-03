-- =============================================
-- RENDIMIENTO (auditoría 2026-12, punto 2.2): políticas permisivas solapadas
--
-- Con varias políticas PERMISSIVE para la misma tabla/acción/rol, Postgres las
-- evalúa TODAS en cada fila y las combina con OR. Se fusionan en una por acción:
--   USING      = OR de los USING
--   WITH CHECK = OR de (WITH CHECK, o USING si la política no tenía)
-- Las políticas FOR ALL se desdoblan en SELECT/INSERT/UPDATE/DELETE.
-- Nombres resultantes: <tabla>_<accion>.
--
-- Además:
--   - tnotificaciones: se quita "Administradores pueden crear notificaciones",
--     redundante con insert_notifications (authenticated, WITH CHECK true).
--
-- Verificado (transacción con ROLLBACK): para los 7 usuarios reales y las 11
-- tablas, mismo número de filas visibles y actualizables antes y después.
-- =============================================
DROP POLICY IF EXISTS "Administradores pueden crear notificaciones" ON public.tnotificaciones;

DO $$
DECLARE
  t TEXT;
  acc TEXT;
  pols RECORD;
  usar TEXT;
  chk TEXT;
  v_roles TEXT;
  n INT;
  n_roles INT;
BEGIN
  CREATE TEMP TABLE _pol AS SELECT * FROM pg_policies LIMIT 0;

  FOREACH t IN ARRAY ARRAY['empresas', 'equipamiento_personal', 'formacion_personal', 'historial_medico',
                           'tnotificaciones', 'traslados_eventos', 'ttipos_paciente', 'turnos',
                           'usuario_roles', 'usuarios', 'vestuario'] LOOP
    DELETE FROM _pol;
    INSERT INTO _pol SELECT * FROM pg_policies
     WHERE schemaname = 'public' AND tablename = t AND permissive = 'PERMISSIVE';

    FOR acc IN SELECT unnest(ARRAY['SELECT', 'INSERT', 'UPDATE', 'DELETE']) LOOP
      SELECT count(*), count(DISTINCT p.roles::text), min(p.roles::text)
        INTO n, n_roles, v_roles
        FROM _pol p WHERE p.cmd IN (acc, 'ALL');
      CONTINUE WHEN n = 0;
      IF n_roles <> 1 THEN
        RAISE EXCEPTION 'Tabla %/%: políticas con roles distintos, no se fusionan', t, acc;
      END IF;

      SELECT string_agg('(' || p.qual || ')', ' OR ') INTO usar
        FROM _pol p WHERE p.cmd IN (acc, 'ALL') AND p.qual IS NOT NULL;
      SELECT string_agg('(' || coalesce(p.with_check, p.qual) || ')', ' OR ') INTO chk
        FROM _pol p WHERE p.cmd IN (acc, 'ALL');

      EXECUTE format('CREATE POLICY %I ON public.%I AS PERMISSIVE FOR %s TO %s %s %s',
        t || '_' || lower(acc) || '_v2', t, acc, trim(BOTH '{}' FROM v_roles),
        CASE WHEN acc IN ('SELECT', 'UPDATE', 'DELETE') THEN 'USING (' || usar || ')' ELSE '' END,
        CASE WHEN acc IN ('INSERT', 'UPDATE') THEN 'WITH CHECK (' || chk || ')' ELSE '' END);
    END LOOP;

    FOR pols IN SELECT p.policyname FROM _pol p LOOP
      EXECUTE format('DROP POLICY %I ON public.%I', pols.policyname, t);
    END LOOP;

    FOR pols IN SELECT policyname FROM pg_policies
                 WHERE schemaname = 'public' AND tablename = t AND policyname LIKE '%\_v2' LOOP
      EXECUTE format('ALTER POLICY %I ON public.%I RENAME TO %I',
        pols.policyname, t, left(pols.policyname, length(pols.policyname) - 3));
    END LOOP;
  END LOOP;

  DROP TABLE _pol;
END $$;
