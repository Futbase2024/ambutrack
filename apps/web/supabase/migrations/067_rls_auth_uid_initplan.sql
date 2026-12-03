-- =============================================
-- RENDIMIENTO (auditoría 2026-12, punto 2.1): RLS con auth.*() evaluado una vez
--
-- En una política, `auth.uid()` se evalúa POR FILA. Envuelto en un subselect
-- `(select auth.uid())` Postgres lo calcula una sola vez por consulta (initPlan).
-- Afectaba a 63 políticas (linter: auth_rls_initplan).
--
-- Reescritura automática: solo se sustituyen las llamadas auth.uid()/auth.jwt()/
-- auth.role() que no estaban ya envueltas; el resto de cada expresión no cambia.
-- Ensayado en transacción: 0 políticas pendientes y ninguna con cambios de
-- significado (solo re-deparseo de casts equivalentes en servicios_old).
-- Idempotente: volver a ejecutarla no hace nada.
-- =============================================
DO $$
DECLARE
  r RECORD;
  q TEXT;
  c TEXT;
  re CONSTANT TEXT := '(?<!SELECT )auth\.(uid|jwt|role)\(\)';
BEGIN
  FOR r IN
    SELECT * FROM pg_policies
     WHERE schemaname = 'public'
       AND coalesce(qual, '') || ' ' || coalesce(with_check, '') ~ re
  LOOP
    q := regexp_replace(r.qual, re, '(SELECT auth.\1())', 'g');
    c := regexp_replace(r.with_check, re, '(SELECT auth.\1())', 'g');
    IF q IS NOT NULL THEN
      EXECUTE format('ALTER POLICY %I ON %I.%I USING (%s)', r.policyname, r.schemaname, r.tablename, q);
    END IF;
    IF c IS NOT NULL THEN
      EXECUTE format('ALTER POLICY %I ON %I.%I WITH CHECK (%s)', r.policyname, r.schemaname, r.tablename, c);
    END IF;
  END LOOP;
END $$;
