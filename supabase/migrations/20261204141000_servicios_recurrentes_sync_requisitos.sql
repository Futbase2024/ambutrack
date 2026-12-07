-- =============================================================================
-- servicios_recurrentes: requisitos del paciente coherentes con el servicio padre
-- =============================================================================
-- La web solo guarda los requisitos en `servicios`; en servicios_recurrentes
-- quedaban siempre a false y la ficha del recurrente no mostraba nada.
-- Se copian del padre (backfill) y se mantienen al editar el servicio.
-- (Los traslados ya no dependen de estos booleanos: heredan de `servicios`.)
-- =============================================================================

UPDATE public.servicios_recurrentes sr SET
  requiere_camilla = s.requiere_camilla,
  requiere_silla_ruedas = s.requiere_silla_ruedas,
  requiere_acompanante = s.requiere_acompanante,
  requiere_ayuda = s.requiere_ayuda
FROM public.servicios s
WHERE sr.id_servicio = s.id;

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

  UPDATE servicios_recurrentes SET
    requiere_camilla = NEW.requiere_camilla,
    requiere_silla_ruedas = NEW.requiere_silla_ruedas,
    requiere_acompanante = NEW.requiere_acompanante,
    requiere_ayuda = NEW.requiere_ayuda
  WHERE id_servicio = NEW.id;

  RETURN NEW;
END;
$$;

-- Al crear o guardar el recurrente se fuerzan los requisitos del padre
-- (la web envía false al actualizar el recurrente desde el wizard)
CREATE OR REPLACE FUNCTION public.fn_servicio_rec_heredar_requisitos()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_s RECORD;
BEGIN
  SELECT requiere_camilla, requiere_silla_ruedas, requiere_acompanante, requiere_ayuda
  INTO v_s FROM servicios WHERE id = NEW.id_servicio;
  IF FOUND THEN
    NEW.requiere_camilla := v_s.requiere_camilla;
    NEW.requiere_silla_ruedas := v_s.requiere_silla_ruedas;
    NEW.requiere_acompanante := v_s.requiere_acompanante;
    NEW.requiere_ayuda := v_s.requiere_ayuda;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_servicio_rec_heredar_requisitos ON public.servicios_recurrentes;
CREATE TRIGGER trg_servicio_rec_heredar_requisitos
  BEFORE INSERT OR UPDATE ON public.servicios_recurrentes
  FOR EACH ROW EXECUTE FUNCTION public.fn_servicio_rec_heredar_requisitos();
