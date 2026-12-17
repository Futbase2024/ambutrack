-- Al cerrar una jornada, los avisos de "Jornada sin cerrar" de esa jornada
-- dejan de tener sentido: se marcan como leídos para todos los destinatarios
-- (trabajador y coordinación). Cubre cualquier vía de cierre: móvil, jefatura, etc.

CREATE OR REPLACE FUNCTION public.fn_inicios_turno_resolver_avisos_jornada()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  UPDATE tnotificaciones
  SET leida = true,
      fecha_lectura = now(),
      updated_at = now()
  WHERE leida = false
    AND entidad_tipo = 'inicio_turno'
    AND entidad_id = NEW.id::text
    AND metadata ->> 'origen' IN ('jornada_sin_cerrar', 'jornada_excedida');
  RETURN NULL;
END;
$function$;

REVOKE ALL ON FUNCTION public.fn_inicios_turno_resolver_avisos_jornada() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS trg_inicios_turno_resolver_avisos_jornada ON public.inicios_turno;
CREATE TRIGGER trg_inicios_turno_resolver_avisos_jornada
  AFTER UPDATE OF fin_turno_at ON public.inicios_turno
  FOR EACH ROW
  WHEN (OLD.fin_turno_at IS NULL AND NEW.fin_turno_at IS NOT NULL)
  EXECUTE FUNCTION public.fn_inicios_turno_resolver_avisos_jornada();

-- Avisos que ya quedaron colgados de jornadas cerradas
UPDATE public.tnotificaciones n
SET leida = true, fecha_lectura = now(), updated_at = now()
FROM public.inicios_turno it
WHERE n.leida = false
  AND n.entidad_tipo = 'inicio_turno'
  AND n.entidad_id = it.id::text
  AND n.metadata ->> 'origen' IN ('jornada_sin_cerrar', 'jornada_excedida')
  AND it.fin_turno_at IS NOT NULL;
