-- =============================================================================
-- Modo de traslado del paciente y número de acompañantes
-- =============================================================================
-- Problema:
--   * El formulario web pide la movilidad (sentado, silla, camilla, camilla de
--     palas, silla eléctrica, otros) y el número de acompañantes, pero solo se
--     guardaban como booleanos (requiere_camilla / requiere_silla_ruedas /
--     requiere_acompanante) y se perdía el detalle.
--   * Los traslados generados copiaban los requisitos de servicios_recurrentes,
--     donde la web nunca los rellena (siempre false), y requiere_ayuda no se
--     copiaba nunca. Resultado: la app del conductor no veía camilla/ayuda.
--
-- Solución:
--   * Nuevas columnas modo_traslado y num_acompanantes en servicios y traslados.
--   * Trigger de coherencia: los booleanos requiere_* se derivan siempre de
--     modo_traslado / num_acompanantes (y al revés si un cliente antiguo solo
--     escribe los booleanos), para no romper la planificación web.
--   * Al crear un traslado con id_servicio se heredan modo, acompañantes y
--     ayuda del servicio padre (fuente de verdad).
--   * Al editar el servicio se propagan a los traslados aún no iniciados.
-- =============================================================================

-- 1. Columnas ---------------------------------------------------------------
ALTER TABLE public.servicios
  ADD COLUMN IF NOT EXISTS modo_traslado TEXT,
  ADD COLUMN IF NOT EXISTS num_acompanantes SMALLINT NOT NULL DEFAULT 0;

ALTER TABLE public.traslados
  ADD COLUMN IF NOT EXISTS modo_traslado TEXT,
  ADD COLUMN IF NOT EXISTS num_acompanantes SMALLINT NOT NULL DEFAULT 0;

COMMENT ON COLUMN public.servicios.modo_traslado IS
  'Cómo viaja el paciente: sentado, silla_ruedas, camilla, camilla_palas, silla_electrica, otros';
COMMENT ON COLUMN public.servicios.num_acompanantes IS 'Número de acompañantes del paciente';
COMMENT ON COLUMN public.traslados.modo_traslado IS
  'Heredado de servicios.modo_traslado al generar el traslado';
COMMENT ON COLUMN public.traslados.num_acompanantes IS
  'Heredado de servicios.num_acompanantes al generar el traslado';

-- 2. Backfill ---------------------------------------------------------------
UPDATE public.servicios SET
  modo_traslado = CASE
    WHEN requiere_camilla THEN 'camilla'
    WHEN requiere_silla_ruedas THEN 'silla_ruedas'
    ELSE 'sentado' END,
  num_acompanantes = CASE WHEN requiere_acompanante THEN 1 ELSE 0 END
WHERE modo_traslado IS NULL;

-- Traslados no iniciados: heredan del servicio padre (corrige los generados mal)
UPDATE public.traslados t SET
  modo_traslado = s.modo_traslado,
  num_acompanantes = s.num_acompanantes,
  requiere_ayuda = COALESCE(s.requiere_ayuda, false),
  requiere_camilla = s.modo_traslado IN ('camilla', 'camilla_palas'),
  requiere_silla_ruedas = s.modo_traslado IN ('silla_ruedas', 'silla_electrica'),
  requiere_acompanante = s.num_acompanantes > 0
FROM public.servicios s
WHERE t.id_servicio = s.id
  AND t.estado IN ('pendiente', 'asignado', 'enviado', 'recibido_conductor');

-- Resto (históricos o sin servicio): se deriva de sus propios booleanos
UPDATE public.traslados SET
  modo_traslado = CASE
    WHEN requiere_camilla THEN 'camilla'
    WHEN requiere_silla_ruedas THEN 'silla_ruedas'
    ELSE 'sentado' END,
  num_acompanantes = CASE WHEN requiere_acompanante THEN 1 ELSE 0 END
WHERE modo_traslado IS NULL;

ALTER TABLE public.servicios ALTER COLUMN modo_traslado SET DEFAULT 'sentado';
ALTER TABLE public.servicios ALTER COLUMN modo_traslado SET NOT NULL;
ALTER TABLE public.traslados ALTER COLUMN modo_traslado SET NOT NULL;

ALTER TABLE public.servicios
  ADD CONSTRAINT servicios_modo_traslado_check CHECK (modo_traslado IN
    ('sentado', 'silla_ruedas', 'camilla', 'camilla_palas', 'silla_electrica', 'otros')),
  ADD CONSTRAINT servicios_num_acompanantes_check CHECK (num_acompanantes BETWEEN 0 AND 10);

ALTER TABLE public.traslados
  ADD CONSTRAINT traslados_modo_traslado_check CHECK (modo_traslado IN
    ('sentado', 'silla_ruedas', 'camilla', 'camilla_palas', 'silla_electrica', 'otros')),
  ADD CONSTRAINT traslados_num_acompanantes_check CHECK (num_acompanantes BETWEEN 0 AND 10);

-- 3. Herencia del servicio padre al crear el traslado -------------------------
-- Las funciones generadoras no envían modo_traslado: si llega NULL y hay
-- id_servicio, se toma del servicio (ignora los booleanos de servicios_recurrentes).
CREATE OR REPLACE FUNCTION public.fn_traslado_heredar_movilidad_servicio()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_servicio RECORD;
BEGIN
  IF NEW.modo_traslado IS NOT NULL OR NEW.id_servicio IS NULL THEN
    RETURN NEW;
  END IF;

  SELECT modo_traslado, num_acompanantes, requiere_ayuda
  INTO v_servicio
  FROM servicios
  WHERE id = NEW.id_servicio;

  IF FOUND THEN
    NEW.modo_traslado := v_servicio.modo_traslado;
    NEW.num_acompanantes := v_servicio.num_acompanantes;
    NEW.requiere_ayuda := COALESCE(v_servicio.requiere_ayuda, false);
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_1_heredar_movilidad_servicio ON public.traslados;
CREATE TRIGGER trg_1_heredar_movilidad_servicio
  BEFORE INSERT ON public.traslados
  FOR EACH ROW EXECUTE FUNCTION public.fn_traslado_heredar_movilidad_servicio();

-- 4. Coherencia modo_traslado/num_acompanantes <-> booleanos requiere_* --------
CREATE OR REPLACE FUNCTION public.fn_sync_modo_traslado()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  -- Modo de traslado
  IF TG_OP = 'INSERT' THEN
    IF NEW.modo_traslado IS NULL THEN
      NEW.modo_traslado := CASE
        WHEN COALESCE(NEW.requiere_camilla, false) THEN 'camilla'
        WHEN COALESCE(NEW.requiere_silla_ruedas, false) THEN 'silla_ruedas'
        ELSE 'sentado' END;
    END IF;
  ELSIF NEW.modo_traslado IS NOT DISTINCT FROM OLD.modo_traslado
    AND (NEW.requiere_camilla IS DISTINCT FROM OLD.requiere_camilla
      OR NEW.requiere_silla_ruedas IS DISTINCT FROM OLD.requiere_silla_ruedas) THEN
    -- Cliente antiguo que solo escribe los booleanos
    NEW.modo_traslado := CASE
      WHEN COALESCE(NEW.requiere_camilla, false) THEN 'camilla'
      WHEN COALESCE(NEW.requiere_silla_ruedas, false) THEN 'silla_ruedas'
      ELSE 'sentado' END;
  END IF;

  -- Acompañantes
  IF TG_OP = 'INSERT' THEN
    IF COALESCE(NEW.num_acompanantes, 0) = 0 AND COALESCE(NEW.requiere_acompanante, false) THEN
      NEW.num_acompanantes := 1;
    END IF;
  ELSIF NEW.num_acompanantes IS NOT DISTINCT FROM OLD.num_acompanantes
    AND NEW.requiere_acompanante IS DISTINCT FROM OLD.requiere_acompanante THEN
    NEW.num_acompanantes := CASE
      WHEN COALESCE(NEW.requiere_acompanante, false) THEN GREATEST(OLD.num_acompanantes, 1)
      ELSE 0 END;
  END IF;
  NEW.num_acompanantes := COALESCE(NEW.num_acompanantes, 0);

  -- Booleanos siempre derivados (los usa la planificación web)
  NEW.requiere_camilla := NEW.modo_traslado IN ('camilla', 'camilla_palas');
  NEW.requiere_silla_ruedas := NEW.modo_traslado IN ('silla_ruedas', 'silla_electrica');
  NEW.requiere_acompanante := NEW.num_acompanantes > 0;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_2_sync_modo_traslado ON public.traslados;
CREATE TRIGGER trg_2_sync_modo_traslado
  BEFORE INSERT OR UPDATE ON public.traslados
  FOR EACH ROW EXECUTE FUNCTION public.fn_sync_modo_traslado();

DROP TRIGGER IF EXISTS trg_sync_modo_traslado ON public.servicios;
CREATE TRIGGER trg_sync_modo_traslado
  BEFORE INSERT OR UPDATE ON public.servicios
  FOR EACH ROW EXECUTE FUNCTION public.fn_sync_modo_traslado();

-- 5. Propagar cambios del servicio a sus traslados no iniciados -------------------
CREATE OR REPLACE FUNCTION public.fn_servicio_propagar_movilidad()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  UPDATE traslados SET
    modo_traslado = NEW.modo_traslado,
    num_acompanantes = NEW.num_acompanantes,
    requiere_ayuda = COALESCE(NEW.requiere_ayuda, false)
  WHERE id_servicio = NEW.id
    AND estado IN ('pendiente', 'asignado', 'enviado', 'recibido_conductor');
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_servicio_propagar_movilidad ON public.servicios;
CREATE TRIGGER trg_servicio_propagar_movilidad
  AFTER UPDATE OF modo_traslado, num_acompanantes, requiere_ayuda,
    requiere_camilla, requiere_silla_ruedas, requiere_acompanante ON public.servicios
  FOR EACH ROW
  WHEN (OLD.modo_traslado IS DISTINCT FROM NEW.modo_traslado
     OR OLD.num_acompanantes IS DISTINCT FROM NEW.num_acompanantes
     OR OLD.requiere_ayuda IS DISTINCT FROM NEW.requiere_ayuda)
  EXECUTE FUNCTION public.fn_servicio_propagar_movilidad();
