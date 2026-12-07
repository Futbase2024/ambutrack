-- =====================================================================
-- fecha_enviado = momento en que el traslado llega al conductor
-- =====================================================================
-- Ningún flujo pasaba por el estado 'enviado' (asignado → recibido_conductor),
-- así que fecha_enviado quedaba siempre NULL y la columna "H. Env" / el paso
-- "Enviado" del seguimiento nunca se mostraban.
--
-- Regla: al asignar (o cambiar) el conductor se sella fecha_enviado con la
-- fecha de asignación (o la hora local actual). Al quitar el conductor se
-- limpia. El estado NO cambia (sigue 'asignado').
--
-- Las fechas de traslados se guardan en hora local (timestamp sin zona), por
-- eso se usa Europe/Madrid y no NOW() en UTC.
-- =====================================================================

CREATE OR REPLACE FUNCTION public.set_fecha_enviado_traslado()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
DECLARE
  v_ahora_local TIMESTAMP := (NOW() AT TIME ZONE 'Europe/Madrid');
BEGIN
  IF TG_OP = 'INSERT' THEN
    IF NEW.id_conductor IS NOT NULL AND NEW.fecha_enviado IS NULL THEN
      NEW.fecha_enviado := COALESCE(NEW.fecha_asignacion, v_ahora_local);
      NEW.usuario_envio := COALESCE(NEW.usuario_envio, NEW.usuario_asignacion, auth.uid());
    END IF;
    RETURN NEW;
  END IF;

  -- UPDATE: solo si cambia el conductor
  IF NEW.id_conductor IS DISTINCT FROM OLD.id_conductor THEN
    IF NEW.id_conductor IS NULL THEN
      NEW.fecha_enviado := NULL;
      NEW.usuario_envio := NULL;
    ELSE
      NEW.fecha_enviado := CASE
        WHEN NEW.fecha_asignacion IS DISTINCT FROM OLD.fecha_asignacion
          AND NEW.fecha_asignacion IS NOT NULL THEN NEW.fecha_asignacion
        ELSE v_ahora_local
      END;
      NEW.usuario_envio := COALESCE(auth.uid(), NEW.usuario_asignacion);
    END IF;
  ELSIF NEW.id_conductor IS NOT NULL AND NEW.fecha_enviado IS NULL THEN
    -- Reasignación que resetea fechas sin cambiar de conductor
    NEW.fecha_enviado := COALESCE(NEW.fecha_asignacion, v_ahora_local);
  END IF;

  RETURN NEW;
END;
$function$;

DROP TRIGGER IF EXISTS trigger_set_fecha_enviado_traslado ON public.traslados;
CREATE TRIGGER trigger_set_fecha_enviado_traslado
  BEFORE INSERT OR UPDATE ON public.traslados
  FOR EACH ROW EXECUTE FUNCTION public.set_fecha_enviado_traslado();

-- Backfill: traslados con conductor y sin fecha_enviado
UPDATE public.traslados
SET fecha_enviado = fecha_asignacion,
    usuario_envio = COALESCE(usuario_envio, usuario_asignacion)
WHERE id_conductor IS NOT NULL
  AND fecha_enviado IS NULL
  AND fecha_asignacion IS NOT NULL;
