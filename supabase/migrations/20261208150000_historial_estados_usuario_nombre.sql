-- Cronología del traslado en el móvil: quién hizo cada cambio de estado.
--
-- El conductor no puede leer tpersonal de otras personas (RLS), así que el
-- nombre se guarda desnormalizado en el historial al registrar el cambio
-- (igual que matricula_vehiculo en traslados). El trigger lee la fila
-- tpersonal del propio usuario, que la RLS sí permite.

ALTER TABLE public.historial_estados_traslado
  ADD COLUMN IF NOT EXISTS usuario_nombre TEXT;

COMMENT ON COLUMN public.historial_estados_traslado.usuario_nombre IS
  'Nombre (MAYÚSCULAS) de quien hizo el cambio, en el momento del cambio. NULL si fue un proceso automático.';

CREATE OR REPLACE FUNCTION public.registrar_cambio_estado_traslado()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_ahora_local TIMESTAMP := (NOW() AT TIME ZONE 'Europe/Madrid');
  v_fecha       TIMESTAMP;
  v_ubicacion   JSONB;
  v_usuario     UUID;
  v_nombre      TEXT;
BEGIN
  IF OLD.estado IS NOT DISTINCT FROM NEW.estado THEN
    RETURN NEW;
  END IF;

  CASE NEW.estado
    WHEN 'asignado' THEN
      IF NEW.fecha_asignacion IS DISTINCT FROM OLD.fecha_asignacion THEN v_fecha := NEW.fecha_asignacion; END IF;
    WHEN 'enviado' THEN
      IF NEW.fecha_enviado IS DISTINCT FROM OLD.fecha_enviado THEN v_fecha := NEW.fecha_enviado; END IF;
    WHEN 'recibido_conductor' THEN
      IF NEW.fecha_recibido_conductor IS DISTINCT FROM OLD.fecha_recibido_conductor THEN
        v_fecha := NEW.fecha_recibido_conductor;
      END IF;
    WHEN 'en_origen' THEN
      IF NEW.fecha_en_origen IS DISTINCT FROM OLD.fecha_en_origen THEN v_fecha := NEW.fecha_en_origen; END IF;
      v_ubicacion := NEW.ubicacion_en_origen;
    WHEN 'saliendo_origen' THEN
      IF NEW.fecha_saliendo_origen IS DISTINCT FROM OLD.fecha_saliendo_origen THEN
        v_fecha := NEW.fecha_saliendo_origen;
      END IF;
      v_ubicacion := NEW.ubicacion_saliendo_origen;
    WHEN 'en_destino' THEN
      IF NEW.fecha_en_destino IS DISTINCT FROM OLD.fecha_en_destino THEN v_fecha := NEW.fecha_en_destino; END IF;
      v_ubicacion := NEW.ubicacion_en_destino;
    WHEN 'finalizado' THEN
      IF NEW.fecha_finalizado IS DISTINCT FROM OLD.fecha_finalizado THEN v_fecha := NEW.fecha_finalizado; END IF;
      v_ubicacion := NEW.ubicacion_finalizado;
    WHEN 'cancelado' THEN
      IF NEW.fecha_cancelacion IS DISTINCT FROM OLD.fecha_cancelacion THEN v_fecha := NEW.fecha_cancelacion; END IF;
    WHEN 'suspendido' THEN
      IF NEW.fecha_suspendido IS DISTINCT FROM OLD.fecha_suspendido THEN v_fecha := NEW.fecha_suspendido; END IF;
    WHEN 'no_realizado' THEN
      IF NEW.fecha_no_realizado IS DISTINCT FROM OLD.fecha_no_realizado THEN
        v_fecha := NEW.fecha_no_realizado;
      END IF;
    ELSE
      NULL;
  END CASE;

  v_fecha := COALESCE(v_fecha, v_ahora_local);

  SELECT p.id, NULLIF(UPPER(TRIM(CONCAT_WS(' ', p.nombre, p.apellidos))), '')
    INTO v_usuario, v_nombre
    FROM public.tpersonal p
   WHERE p.usuario_id = auth.uid()
   LIMIT 1;

  INSERT INTO public.historial_estados_traslado (
    id_traslado, estado_anterior, estado_nuevo, id_usuario, usuario_nombre, ubicacion, fecha_cambio
  ) VALUES (
    NEW.id, OLD.estado, NEW.estado, COALESCE(v_usuario, auth.uid()), v_nombre, v_ubicacion, v_fecha
  );

  RETURN NEW;
END;
$function$;

-- Rellenar el histórico existente (id_usuario es el id de tpersonal o, en
-- registros antiguos, el auth.uid())
UPDATE public.historial_estados_traslado h
   SET usuario_nombre = NULLIF(UPPER(TRIM(CONCAT_WS(' ', p.nombre, p.apellidos))), '')
  FROM public.tpersonal p
 WHERE h.usuario_nombre IS NULL
   AND h.id_usuario IS NOT NULL
   AND (p.id = h.id_usuario OR p.usuario_id = h.id_usuario);
