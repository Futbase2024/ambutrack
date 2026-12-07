-- =====================================================================
-- Historial de estados de traslados: el trigger pasa a ser la ÚNICA fuente
-- =====================================================================
-- Antes cada cambio de estado se registraba DOS veces:
--   1) La app/web insertaba en historial_estados_traslado (hora Madrid,
--      id de tpersonal, ubicación).
--   2) El trigger registrar_cambio_estado_traslado insertaba otra fila con
--      now() (UTC → 1h/2h de desfase), un updated_by antiguo como usuario y
--      sin ubicación.
--
-- Convenio de las columnas de hora de `traslados` (timestamp SIN zona):
-- hora local de Europe/Madrid (es lo que envían app y web).
--
-- Ahora:
--   * El trigger toma la hora real de la crona del nuevo estado (la que envía
--     la app, incluida la hora original de los cambios sincronizados offline)
--     y la ubicación de ese estado.
--   * El usuario es el tpersonal del usuario autenticado (lo que muestra la web).
--   * set_fechas_estado_traslado rellena las cronas que falten en hora Madrid.
--   * La app deja de insertar en historial (datasource).
-- =====================================================================

CREATE OR REPLACE FUNCTION public.registrar_cambio_estado_traslado()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = public, pg_temp
AS $$
DECLARE
  v_ahora_local TIMESTAMP := (NOW() AT TIME ZONE 'Europe/Madrid');
  v_fecha       TIMESTAMP;
  v_ubicacion   JSONB;
  v_usuario     UUID;
BEGIN
  IF OLD.estado IS NOT DISTINCT FROM NEW.estado THEN
    RETURN NEW;
  END IF;

  -- Hora y ubicación del nuevo estado. Solo vale la crona si la ha puesto
  -- ESTE update (si es la misma que antes, viene de un ciclo anterior)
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

  SELECT p.id INTO v_usuario FROM public.tpersonal p WHERE p.usuario_id = auth.uid() LIMIT 1;

  INSERT INTO public.historial_estados_traslado (
    id_traslado, estado_anterior, estado_nuevo, id_usuario, ubicacion, fecha_cambio
  ) VALUES (
    NEW.id, OLD.estado, NEW.estado, COALESCE(v_usuario, auth.uid()), v_ubicacion, v_fecha
  );

  RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION public.set_fechas_estado_traslado()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
DECLARE
  current_user_id UUID := auth.uid();
  v_ahora_local TIMESTAMP := (NOW() AT TIME ZONE 'Europe/Madrid');
BEGIN
  IF OLD.estado IS DISTINCT FROM NEW.estado THEN
    -- Quien hace el cambio (no un updated_by heredado de otra edición)
    IF current_user_id IS NOT NULL THEN
      NEW.updated_by := current_user_id;
    END IF;

    CASE NEW.estado
      WHEN 'asignado' THEN
        IF NEW.fecha_asignacion IS NULL THEN NEW.fecha_asignacion := v_ahora_local; END IF;
        IF NEW.usuario_asignacion IS NULL AND current_user_id IS NOT NULL THEN
          NEW.usuario_asignacion := current_user_id;
        END IF;
      WHEN 'enviado' THEN
        IF NEW.fecha_enviado IS NULL THEN NEW.fecha_enviado := v_ahora_local; END IF;
        IF NEW.usuario_envio IS NULL AND current_user_id IS NOT NULL THEN
          NEW.usuario_envio := current_user_id;
        END IF;
      WHEN 'recibido_conductor' THEN
        IF NEW.fecha_recibido_conductor IS NULL THEN NEW.fecha_recibido_conductor := v_ahora_local; END IF;
      WHEN 'en_origen' THEN
        IF NEW.fecha_en_origen IS NULL THEN NEW.fecha_en_origen := v_ahora_local; END IF;
      WHEN 'saliendo_origen' THEN
        IF NEW.fecha_saliendo_origen IS NULL THEN NEW.fecha_saliendo_origen := v_ahora_local; END IF;
      WHEN 'en_destino' THEN
        IF NEW.fecha_en_destino IS NULL THEN NEW.fecha_en_destino := v_ahora_local; END IF;
      WHEN 'finalizado' THEN
        IF NEW.fecha_finalizado IS NULL THEN NEW.fecha_finalizado := v_ahora_local; END IF;
      WHEN 'cancelado' THEN
        IF NEW.fecha_cancelacion IS NULL THEN NEW.fecha_cancelacion := v_ahora_local; END IF;
        IF NEW.usuario_cancelacion IS NULL AND current_user_id IS NOT NULL THEN
          NEW.usuario_cancelacion := current_user_id;
        END IF;
      WHEN 'suspendido' THEN
        IF NEW.fecha_suspendido IS NULL THEN NEW.fecha_suspendido := v_ahora_local; END IF;
      WHEN 'no_realizado' THEN
        IF NEW.fecha_no_realizado IS NULL THEN NEW.fecha_no_realizado := v_ahora_local; END IF;
      ELSE
        NULL;
    END CASE;
  END IF;

  RETURN NEW;
END;
$$;

-- Valor por defecto coherente con el convenio (hora Madrid)
ALTER TABLE public.historial_estados_traslado
  ALTER COLUMN fecha_cambio SET DEFAULT (NOW() AT TIME ZONE 'Europe/Madrid');
