-- Fichar en un día de ausencia o vacaciones APROBADAS.
--
-- - fn_ausencia_aprobada_en: motivo de la ausencia/vacaciones aprobada de una persona en un día (o null).
-- - fn_mi_ausencia_hoy: lo mismo para el usuario autenticado y hoy (hora Madrid). La usa la app
--   móvil antes de iniciar turno.
-- - Triggers: no se puede crear un turno desde la app ni registrar un inicio de turno en un día
--   con ausencia aprobada. Para trabajar ese día, coordinación anula o acorta la ausencia.
-- - registros_horarios NO se bloquea: los fichajes sin conexión se descartarían al sincronizar y
--   se perdería el registro de jornada. Esos casos se señalan en el cuadrante web.
-- - Limpieza: turnos pasados no iniciados que chocan con ausencias aprobadas (la limpieza del
--   14/12 solo tocó de hoy en adelante).

CREATE OR REPLACE FUNCTION public.fn_ausencia_aprobada_en(p_id_personal uuid, p_dia date)
RETURNS text
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public'
AS $$
  SELECT motivo FROM (
    SELECT coalesce(ta.nombre, 'Ausencia') AS motivo, a.fecha_inicio
      FROM public.ausencias a
      LEFT JOIN public.tipos_ausencia ta ON ta.id = a.id_tipo_ausencia
     WHERE a.activo AND lower(a.estado::text) = 'aprobada'
       AND a.id_personal = p_id_personal
       AND p_dia BETWEEN (a.fecha_inicio AT TIME ZONE 'UTC')::date AND (a.fecha_fin AT TIME ZONE 'UTC')::date
    UNION ALL
    SELECT 'Vacaciones', v.fecha_inicio
      FROM public.vacaciones v
     WHERE v.activo AND lower(v.estado::text) = 'aprobada'
       AND v.id_personal = p_id_personal
       AND p_dia BETWEEN (v.fecha_inicio AT TIME ZONE 'UTC')::date AND (v.fecha_fin AT TIME ZONE 'UTC')::date
  ) x
  ORDER BY fecha_inicio DESC
  LIMIT 1;
$$;

REVOKE ALL ON FUNCTION public.fn_ausencia_aprobada_en(uuid, date) FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION public.fn_mi_ausencia_hoy()
RETURNS text
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public'
AS $$
  SELECT public.fn_ausencia_aprobada_en(p.id, (now() AT TIME ZONE 'Europe/Madrid')::date)
    FROM public.tpersonal p
   WHERE p.usuario_id = auth.uid()
   LIMIT 1;
$$;

REVOKE ALL ON FUNCTION public.fn_mi_ausencia_hoy() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_mi_ausencia_hoy() TO authenticated;

-- Turnos creados desde la app (al iniciar turno) en un día de ausencia
CREATE OR REPLACE FUNCTION public.fn_turno_app_en_ausencia()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
DECLARE
  v_motivo text;
BEGIN
  IF NEW.activo IS NOT TRUE OR NEW.origen IS DISTINCT FROM 'app'
     OR NEW."idPersonal" IS NULL OR NEW."idPersonal" !~* '^[0-9a-f-]{36}$' THEN
    RETURN NEW;
  END IF;
  v_motivo := public.fn_ausencia_aprobada_en(NEW."idPersonal"::uuid, (NEW."fechaInicio" AT TIME ZONE 'Europe/Madrid')::date);
  IF v_motivo IS NOT NULL THEN
    RAISE EXCEPTION 'AUSENCIA_APROBADA: %', v_motivo
      USING ERRCODE = 'P0001',
            HINT = 'Ese día tiene una ausencia aprobada. Coordinación debe anularla para poder trabajar.';
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_turno_app_en_ausencia ON public.turnos;
CREATE TRIGGER trg_turno_app_en_ausencia
  BEFORE INSERT ON public.turnos
  FOR EACH ROW EXECUTE FUNCTION public.fn_turno_app_en_ausencia();

-- Inicio de turno en un día de ausencia
CREATE OR REPLACE FUNCTION public.fn_inicio_turno_en_ausencia()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
DECLARE
  v_motivo text;
BEGIN
  v_motivo := public.fn_ausencia_aprobada_en(NEW.personal_id, (coalesce(NEW.created_at, now()) AT TIME ZONE 'Europe/Madrid')::date);
  IF v_motivo IS NOT NULL THEN
    RAISE EXCEPTION 'AUSENCIA_APROBADA: %', v_motivo
      USING ERRCODE = 'P0001',
            HINT = 'Ese día tiene una ausencia aprobada. Coordinación debe anularla para poder trabajar.';
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_inicio_turno_en_ausencia ON public.inicios_turno;
CREATE TRIGGER trg_inicio_turno_en_ausencia
  BEFORE INSERT ON public.inicios_turno
  FOR EACH ROW EXECUTE FUNCTION public.fn_inicio_turno_en_ausencia();

-- Limpieza: turnos pasados, no iniciados, en días de ausencia aprobada
WITH aus AS (
  SELECT a.id_personal, a.fecha_inicio, a.fecha_fin, ta.nombre AS motivo
    FROM public.ausencias a
    LEFT JOIN public.tipos_ausencia ta ON ta.id = a.id_tipo_ausencia
   WHERE a.activo AND lower(a.estado::text) = 'aprobada'
  UNION ALL
  SELECT v.id_personal, v.fecha_inicio, v.fecha_fin, 'Vacaciones'
    FROM public.vacaciones v
   WHERE v.activo AND lower(v.estado::text) = 'aprobada'
)
UPDATE public.turnos t
   SET activo = false,
       "updatedAt" = now(),
       observaciones = trim(concat_ws(' ', t.observaciones, '[Anulado: ' || coalesce(aus.motivo, 'Ausencia') || ']'))
  FROM aus
 WHERE t.activo
   AND t."idPersonal" = aus.id_personal::text
   AND (t."fechaInicio" AT TIME ZONE 'Europe/Madrid')::date
       BETWEEN (aus.fecha_inicio AT TIME ZONE 'UTC')::date AND (aus.fecha_fin AT TIME ZONE 'UTC')::date
   AND NOT EXISTS (SELECT 1 FROM public.inicios_turno i WHERE i.turno_id = t.id);
