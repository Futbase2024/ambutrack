-- Turnos creados desde el cuadrante web (arrastrar/copiar a una celda) guardaban
-- en "fechaInicio"/"fechaFin" la hora del momento de creación en vez de la del
-- turno. Se recalculan a partir del día (hora de Madrid) + horaInicio/horaFin,
-- igual que hace TurnoFechas.de en la web. El día en Madrid es el correcto.

UPDATE public.turnos t
   SET "fechaInicio" = (((t."fechaInicio" AT TIME ZONE 'Europe/Madrid')::date + t."horaInicio"::time)
                        AT TIME ZONE 'Europe/Madrid'),
       "fechaFin"    = (((t."fechaInicio" AT TIME ZONE 'Europe/Madrid')::date
                         + CASE WHEN t."horaFin"::time <= t."horaInicio"::time THEN 1 ELSE 0 END
                         + t."horaFin"::time)
                        AT TIME ZONE 'Europe/Madrid')
 WHERE to_char(t."fechaInicio" AT TIME ZONE 'Europe/Madrid', 'HH24:MI') NOT IN ('00:00', t."horaInicio")
   AND t."horaInicio" ~ '^\d{2}:\d{2}$'
   AND t."horaFin" ~ '^\d{2}:\d{2}$';
