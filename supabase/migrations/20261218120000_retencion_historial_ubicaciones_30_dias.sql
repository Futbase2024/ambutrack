-- Retención del histórico GPS: se conservan solo los últimos 30 días.
-- Un cron diario (03:30 UTC) borra las posiciones más antiguas.
CREATE OR REPLACE FUNCTION public.fn_purgar_historial_ubicaciones()
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
DECLARE
  v_borradas integer;
BEGIN
  DELETE FROM public.thistorial_ubicaciones
  WHERE "timestamp" < now() - interval '30 days';
  GET DIAGNOSTICS v_borradas = ROW_COUNT;
  RETURN v_borradas;
END $$;

REVOKE ALL ON FUNCTION public.fn_purgar_historial_ubicaciones() FROM PUBLIC, anon, authenticated;

SELECT cron.schedule(
  'purgar-historial-ubicaciones',
  '30 3 * * *',
  $$SELECT public.fn_purgar_historial_ubicaciones()$$
);
