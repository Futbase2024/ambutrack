-- =============================================
-- TALLER (auditoría 2026-12, punto 3.4 / plan taller fase 4.1–4.3)
--
-- Mantenimientos, ITV y averías guardaban el taller solo como TEXTO.
-- Se añade taller_id (FK a ttalleres) y se mantiene desde la BD:
--
--   - Trigger BEFORE INSERT/UPDATE: resuelve taller_id a partir del nombre
--     (taller / taller_responsable), sin distinguir mayúsculas y dentro de la
--     misma empresa. Las apps siguen guardando el nombre elegido en el
--     selector del catálogo, así que no hace falta cambiar los modelos.
--   - Trigger AFTER UPDATE OF nombre en ttalleres: si se renombra un taller,
--     el nombre se actualiza en todos los registros enlazados.
--   - Borrar un taller deja taller_id a NULL (se conserva el nombre).
--
-- Relleno inicial verificado antes: 3/3 mantenimientos y 2/2 ITV con taller
-- casan con el catálogo; 0 averías tenían taller; sin nombres duplicados.
-- =============================================

ALTER TABLE public.tmantenimientos
  ADD COLUMN IF NOT EXISTS taller_id UUID REFERENCES public.ttalleres(id) ON DELETE SET NULL;
ALTER TABLE public.titv_revisiones
  ADD COLUMN IF NOT EXISTS taller_id UUID REFERENCES public.ttalleres(id) ON DELETE SET NULL;
ALTER TABLE public.incidencias_vehiculos
  ADD COLUMN IF NOT EXISTS taller_id UUID REFERENCES public.ttalleres(id) ON DELETE SET NULL;

CREATE INDEX IF NOT EXISTS idx_tmantenimientos_taller_id ON public.tmantenimientos (taller_id);
CREATE INDEX IF NOT EXISTS idx_titv_revisiones_taller_id ON public.titv_revisiones (taller_id);
CREATE INDEX IF NOT EXISTS idx_incidencias_vehiculos_taller_id ON public.incidencias_vehiculos (taller_id);

-- Taller del catálogo con ese nombre (prefiere activos y la misma empresa)
CREATE OR REPLACE FUNCTION public.fn_resolver_taller_id(p_nombre TEXT, p_empresa UUID)
RETURNS UUID
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT t.id
    FROM ttalleres t
   WHERE lower(trim(t.nombre)) = lower(trim(p_nombre))
     AND (p_empresa IS NULL OR t.empresa_id IS NULL OR t.empresa_id = p_empresa)
   ORDER BY (t.empresa_id = p_empresa) DESC NULLS LAST, t.activo DESC
   LIMIT 1
$$;

REVOKE EXECUTE ON FUNCTION public.fn_resolver_taller_id(TEXT, UUID) FROM PUBLIC, anon, authenticated;

-- Trigger genérico: TG_ARGV[0] = columna con el nombre del taller
CREATE OR REPLACE FUNCTION public.fn_sincronizar_taller_id()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = public
AS $$
DECLARE
  v_nombre TEXT := to_jsonb(NEW) ->> TG_ARGV[0];
  v_anterior TEXT := CASE WHEN TG_OP = 'UPDATE' THEN to_jsonb(OLD) ->> TG_ARGV[0] END;
BEGIN
  IF TG_OP = 'INSERT' OR v_nombre IS DISTINCT FROM v_anterior OR NEW.taller_id IS NULL THEN
    NEW.taller_id := CASE
      WHEN nullif(trim(v_nombre), '') IS NULL THEN NULL
      ELSE public.fn_resolver_taller_id(v_nombre, NEW.empresa_id)
    END;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_tmantenimientos_taller_id ON public.tmantenimientos;
CREATE TRIGGER trg_tmantenimientos_taller_id
  BEFORE INSERT OR UPDATE ON public.tmantenimientos
  FOR EACH ROW EXECUTE FUNCTION public.fn_sincronizar_taller_id('taller');

DROP TRIGGER IF EXISTS trg_titv_revisiones_taller_id ON public.titv_revisiones;
CREATE TRIGGER trg_titv_revisiones_taller_id
  BEFORE INSERT OR UPDATE ON public.titv_revisiones
  FOR EACH ROW EXECUTE FUNCTION public.fn_sincronizar_taller_id('taller');

DROP TRIGGER IF EXISTS trg_incidencias_vehiculos_taller_id ON public.incidencias_vehiculos;
CREATE TRIGGER trg_incidencias_vehiculos_taller_id
  BEFORE INSERT OR UPDATE ON public.incidencias_vehiculos
  FOR EACH ROW EXECUTE FUNCTION public.fn_sincronizar_taller_id('taller_responsable');

-- Renombrar un taller propaga el nombre a sus registros
CREATE OR REPLACE FUNCTION public.fn_ttalleres_propagar_nombre()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  UPDATE tmantenimientos SET taller = NEW.nombre WHERE taller_id = NEW.id AND taller IS DISTINCT FROM NEW.nombre;
  UPDATE titv_revisiones SET taller = NEW.nombre WHERE taller_id = NEW.id AND taller IS DISTINCT FROM NEW.nombre;
  UPDATE incidencias_vehiculos SET taller_responsable = NEW.nombre
   WHERE taller_id = NEW.id AND taller_responsable IS DISTINCT FROM NEW.nombre;
  RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS trg_ttalleres_propagar_nombre ON public.ttalleres;
CREATE TRIGGER trg_ttalleres_propagar_nombre
  AFTER UPDATE OF nombre ON public.ttalleres
  FOR EACH ROW WHEN (OLD.nombre IS DISTINCT FROM NEW.nombre)
  EXECUTE FUNCTION public.fn_ttalleres_propagar_nombre();

REVOKE EXECUTE ON FUNCTION public.fn_sincronizar_taller_id() FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.fn_ttalleres_propagar_nombre() FROM PUBLIC, anon, authenticated;

-- Relleno inicial
UPDATE public.tmantenimientos SET taller_id = public.fn_resolver_taller_id(taller, empresa_id)
 WHERE taller_id IS NULL AND nullif(trim(taller), '') IS NOT NULL;
UPDATE public.titv_revisiones SET taller_id = public.fn_resolver_taller_id(taller, empresa_id)
 WHERE taller_id IS NULL AND nullif(trim(taller), '') IS NOT NULL;
UPDATE public.incidencias_vehiculos SET taller_id = public.fn_resolver_taller_id(taller_responsable, empresa_id)
 WHERE taller_id IS NULL AND nullif(trim(taller_responsable), '') IS NOT NULL;
