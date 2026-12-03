-- =============================================
-- TALLER (auditoría 2026-12, punto 3.2): alertas de mantenimiento en BD
--
-- Antes: la web calculaba las alertas al abrir la pantalla (sin estado ni
-- histórico ni avisos). Ahora:
--
--   talertas_mantenimiento   Una fila por alerta, identificada por `clave`
--                            (tipo + entidad + fecha límite). Estados:
--                            activa → vista / pospuesta → resuelta.
--
--   fn_refrescar_alertas_mantenimiento(p_notificar)
--     Calcula las alertas con las MISMAS reglas que la antigua calculadora
--     de la web y las sincroniza:
--       - nuevas → se insertan (activa)
--       - existentes → se actualizan días/severidad/detalle; se reactivan si:
--           estaban resueltas y reaparecen, la posposición ha vencido,
--           o estando vista/pospuesta su severidad empeora
--       - las que ya no se cumplen → resuelta (automática, con fecha)
--     Avisa a los gestores de flota (push) con UN resumen por ejecución
--     de las alertas aviso/crítica nuevas o que han empeorado.
--     Se ejecuta a diario (pg_cron) y al abrir la pantalla de alertas.
--
--   fn_gestionar_alerta_mantenimiento(id, accion, hasta, nota)
--     Acciones del usuario: vista, posponer (hasta fecha), reactivar, nota.
--
-- Reglas (iguales a la calculadora anterior):
--   Plazos (ITV, seguro, homologación, revisión del vehículo, mantenimiento
--   programado): vencida → crítica; ≤7 días → aviso; ≤30 días → info.
--   Esperas (orden activa en taller, repuesto solicitado/pedido de una orden
--   activa): >21 días → crítica; >7 días → aviso.
--   Vehículos de baja: sin alertas. Fechas en hora de España.
-- =============================================

CREATE TABLE IF NOT EXISTS public.talertas_mantenimiento (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  clave TEXT NOT NULL UNIQUE,
  empresa_id UUID REFERENCES public.empresas(id) ON DELETE CASCADE,
  tipo TEXT NOT NULL CHECK (tipo IN ('itv', 'seguro', 'homologacion', 'mantenimiento_vehiculo',
                                     'mantenimiento_programado', 'orden_abierta', 'repuesto_pendiente')),
  severidad TEXT NOT NULL CHECK (severidad IN ('critica', 'aviso', 'info')),
  vehiculo_id UUID REFERENCES public.tvehiculos(id) ON DELETE CASCADE,
  entidad_id UUID,
  detalle TEXT NOT NULL,
  es_plazo BOOLEAN NOT NULL,
  dias INTEGER NOT NULL,
  fecha_limite DATE,
  datos JSONB NOT NULL DEFAULT '{}'::jsonb,
  estado TEXT NOT NULL DEFAULT 'activa' CHECK (estado IN ('activa', 'vista', 'pospuesta', 'resuelta')),
  pospuesta_hasta DATE,
  nota TEXT,
  gestionada_por UUID REFERENCES public.usuarios(id) ON DELETE SET NULL,
  gestionada_at TIMESTAMPTZ,
  notificada_severidad TEXT CHECK (notificada_severidad IN ('critica', 'aviso', 'info')),
  primera_deteccion TIMESTAMPTZ NOT NULL DEFAULT now(),
  ultima_deteccion TIMESTAMPTZ NOT NULL DEFAULT now(),
  resuelta_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT talertas_pospuesta_con_fecha CHECK (estado <> 'pospuesta' OR pospuesta_hasta IS NOT NULL)
);

COMMENT ON TABLE public.talertas_mantenimiento IS
  'Alertas de mantenimiento de flota con estado e histórico. Se sincronizan con fn_refrescar_alertas_mantenimiento.';

CREATE INDEX IF NOT EXISTS idx_talertas_mant_estado ON public.talertas_mantenimiento (estado);
CREATE INDEX IF NOT EXISTS idx_talertas_mant_vehiculo ON public.talertas_mantenimiento (vehiculo_id);
CREATE INDEX IF NOT EXISTS idx_talertas_mant_empresa ON public.talertas_mantenimiento (empresa_id);
CREATE INDEX IF NOT EXISTS idx_talertas_mant_gestionada_por ON public.talertas_mantenimiento (gestionada_por);

DROP TRIGGER IF EXISTS trg_talertas_mant_updated_at ON public.talertas_mantenimiento;
CREATE TRIGGER trg_talertas_mant_updated_at
  BEFORE UPDATE ON public.talertas_mantenimiento
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

-- RLS: lectura para los roles de taller/flota; escritura solo vía funciones
ALTER TABLE public.talertas_mantenimiento ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.talertas_mantenimiento FROM anon;
GRANT SELECT ON public.talertas_mantenimiento TO authenticated;

DROP POLICY IF EXISTS talertas_mantenimiento_select ON public.talertas_mantenimiento;
CREATE POLICY talertas_mantenimiento_select ON public.talertas_mantenimiento
  FOR SELECT TO authenticated
  USING (public.fn_rol_en(ARRAY['admin', 'jefe_trafico', 'jefe_mantenimiento', 'tecnico']));

-- ---------------------------------------------------------------------------
-- Cálculo y sincronización
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.fn_refrescar_alertas_mantenimiento(p_notificar BOOLEAN DEFAULT true)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_hoy DATE := (now() AT TIME ZONE 'Europe/Madrid')::date;
  v_nuevas INT;
  v_resueltas INT;
  v_avisar INT := 0;
  v_criticas INT := 0;
  v_ejemplos TEXT;
BEGIN
  IF auth.uid() IS NOT NULL
     AND NOT public.fn_rol_en(ARRAY['admin', 'jefe_trafico', 'jefe_mantenimiento', 'tecnico']) THEN
    RAISE EXCEPTION 'No tienes permiso para actualizar las alertas de mantenimiento' USING ERRCODE = '42501';
  END IF;

  -- Una sola ejecución a la vez (cron y pantallas abiertas a la vez)
  PERFORM pg_advisory_xact_lock(hashtext('fn_refrescar_alertas_mantenimiento'));

  DROP TABLE IF EXISTS _alertas_actuales;
  CREATE TEMP TABLE _alertas_actuales ON COMMIT DROP AS
  WITH plazos AS (
    SELECT x.tipo || ':' || v.id || ':' || x.fecha AS clave, v.empresa_id, x.tipo, v.id AS vehiculo_id,
           v.id AS entidad_id, x.concepto, x.fecha, (x.fecha - v_hoy) AS dias,
           jsonb_build_object('Marca / modelo', trim(coalesce(v.marca, '') || ' ' || coalesce(v.modelo, '')),
                              'Estado vehículo', coalesce(v.estado, '-')) AS datos
      FROM tvehiculos v
      CROSS JOIN LATERAL (VALUES
        ('itv', v.proxima_itv, 'ITV'),
        ('seguro', v.fecha_vencimiento_seguro, 'Póliza de seguro'),
        ('homologacion', v.fecha_vencimiento_homologacion, 'Homologación sanitaria'),
        ('mantenimiento_vehiculo', v.proximo_mantenimiento, 'Revisión de mantenimiento')
      ) AS x(tipo, fecha, concepto)
     WHERE coalesce(v.estado, '') <> 'baja' AND x.fecha IS NOT NULL
    UNION ALL
    SELECT 'mantenimiento_programado:' || m.id || ':' || coalesce(m.fecha_programada, m.fecha), m.empresa_id,
           'mantenimiento_programado', m.vehiculo_id, m.id,
           'Mantenimiento ' || CASE m.tipo_mantenimiento WHEN 'basico' THEN 'básico'
                                    ELSE lower(coalesce(m.tipo_mantenimiento, '')) END,
           coalesce(m.fecha_programada, m.fecha), coalesce(m.fecha_programada, m.fecha) - v_hoy,
           jsonb_build_object('Descripción', coalesce(nullif(trim(m.descripcion), ''), '-'),
                              'Taller', coalesce(nullif(trim(m.taller), ''), '-'),
                              'Tipo', coalesce(m.tipo_mantenimiento, '-'))
      FROM tmantenimientos m
      LEFT JOIN tvehiculos v ON v.id = m.vehiculo_id
     WHERE m.estado = 'programado' AND coalesce(m.fecha_programada, m.fecha) IS NOT NULL
       AND coalesce(v.estado, '') <> 'baja'
  ),
  ordenes AS (
    SELECT o.*, (v_hoy - (o.fecha_entrada AT TIME ZONE 'Europe/Madrid')::date) AS dias,
           CASE o.estado WHEN 'abierta' THEN 'Abierta' WHEN 'en_proceso' THEN 'En proceso'
                         ELSE 'Esperando repuestos' END AS estado_txt,
           t.nombre AS taller_nombre
      FROM tordenes_reparacion o
      LEFT JOIN ttalleres t ON t.id = o.taller_id
     WHERE o.estado IN ('abierta', 'en_proceso', 'esperando_repuestos')
  ),
  esperas AS (
    SELECT 'orden_abierta:' || o.id AS clave, o.empresa_id, 'orden_abierta' AS tipo, o.vehiculo_id, o.id AS entidad_id,
           'Orden ' || o.numero_orden || ' lleva ' || o.dias || ' días en taller (' || o.estado_txt || ')' AS detalle,
           o.dias,
           jsonb_build_object('Nº orden', o.numero_orden, 'Taller', coalesce(o.taller_nombre, '-'),
                              'Estado orden', o.estado_txt, 'Prioridad', initcap(o.prioridad),
                              'Entrada', to_char(o.fecha_entrada AT TIME ZONE 'Europe/Madrid', 'DD/MM/YYYY')) AS datos
      FROM ordenes o
    UNION ALL
    SELECT 'repuesto_pendiente:' || r.id, o.empresa_id, 'repuesto_pendiente', o.vehiculo_id, r.id,
           '"' || r.descripcion || '" ' || r.estado || ' hace '
             || (v_hoy - (coalesce(r.fecha_pedido, r.created_at) AT TIME ZONE 'Europe/Madrid')::date) || ' días',
           (v_hoy - (coalesce(r.fecha_pedido, r.created_at) AT TIME ZONE 'Europe/Madrid')::date),
           jsonb_build_object('Repuesto', r.descripcion, 'Referencia', coalesce(r.referencia, '-'),
                              'Proveedor', coalesce(p.nombre, '-'), 'Estado repuesto', initcap(r.estado),
                              'Pedido', coalesce(to_char(r.fecha_pedido AT TIME ZONE 'Europe/Madrid', 'DD/MM/YYYY'), '-'),
                              'Nº orden', o.numero_orden)
      FROM trepuestos_orden r
      JOIN ordenes o ON o.id = r.orden_id
      LEFT JOIN tproveedores_taller p ON p.id = r.proveedor_id
     WHERE r.estado IN ('solicitado', 'pedido')
  )
  SELECT clave, empresa_id, tipo, vehiculo_id, entidad_id,
         concepto || CASE WHEN dias < 0 THEN ' vencida' ELSE ' próxima a vencer' END AS detalle,
         true AS es_plazo, dias, fecha AS fecha_limite, datos,
         CASE WHEN dias < 0 THEN 'critica' WHEN dias <= 7 THEN 'aviso' ELSE 'info' END AS severidad
    FROM plazos WHERE dias <= 30
  UNION ALL
  SELECT clave, empresa_id, tipo, vehiculo_id, entidad_id, detalle, false, dias, NULL::date, datos,
         CASE WHEN dias > 21 THEN 'critica' ELSE 'aviso' END
    FROM esperas WHERE dias > 7;

  -- Nuevas
  INSERT INTO talertas_mantenimiento (clave, empresa_id, tipo, severidad, vehiculo_id, entidad_id, detalle,
                                      es_plazo, dias, fecha_limite, datos)
  SELECT a.clave, a.empresa_id, a.tipo, a.severidad, a.vehiculo_id, a.entidad_id, a.detalle,
         a.es_plazo, a.dias, a.fecha_limite, a.datos
    FROM _alertas_actuales a
   WHERE NOT EXISTS (SELECT 1 FROM talertas_mantenimiento t WHERE t.clave = a.clave);
  GET DIAGNOSTICS v_nuevas = ROW_COUNT;

  -- Existentes: actualizar datos y reactivar cuando corresponda
  UPDATE talertas_mantenimiento t
     SET severidad = a.severidad,
         detalle = a.detalle,
         dias = a.dias,
         datos = a.datos,
         empresa_id = a.empresa_id,
         ultima_deteccion = now(),
         estado = CASE
           WHEN t.estado = 'resuelta' THEN 'activa'
           WHEN t.estado = 'pospuesta' AND t.pospuesta_hasta <= v_hoy THEN 'activa'
           WHEN t.estado IN ('vista', 'pospuesta')
                AND public.fn_rango_severidad(a.severidad) > public.fn_rango_severidad(t.severidad) THEN 'activa'
           ELSE t.estado
         END,
         pospuesta_hasta = CASE
           WHEN t.estado = 'pospuesta' AND (t.pospuesta_hasta <= v_hoy
                OR public.fn_rango_severidad(a.severidad) > public.fn_rango_severidad(t.severidad)) THEN NULL
           ELSE t.pospuesta_hasta
         END,
         resuelta_at = CASE WHEN t.estado = 'resuelta' THEN NULL ELSE t.resuelta_at END
    FROM _alertas_actuales a
   WHERE a.clave = t.clave
     AND (t.estado = 'resuelta' OR t.severidad IS DISTINCT FROM a.severidad OR t.dias IS DISTINCT FROM a.dias
          OR t.detalle IS DISTINCT FROM a.detalle OR t.datos IS DISTINCT FROM a.datos
          OR (t.estado = 'pospuesta' AND t.pospuesta_hasta <= v_hoy) OR t.ultima_deteccion < now() - interval '1 hour');

  -- Las que ya no se cumplen: resueltas automáticamente
  UPDATE talertas_mantenimiento t
     SET estado = 'resuelta', resuelta_at = now(), pospuesta_hasta = NULL
   WHERE t.estado <> 'resuelta'
     AND NOT EXISTS (SELECT 1 FROM _alertas_actuales a WHERE a.clave = t.clave);
  GET DIAGNOSTICS v_resueltas = ROW_COUNT;

  -- Avisos: aviso/crítica nuevas o que han empeorado desde el último aviso
  WITH marcar AS (
    UPDATE talertas_mantenimiento t
       SET notificada_severidad = t.severidad
     WHERE t.estado = 'activa'
       AND t.severidad IN ('aviso', 'critica')
       AND public.fn_rango_severidad(t.severidad) > coalesce(public.fn_rango_severidad(t.notificada_severidad), 0)
    RETURNING t.severidad, t.detalle, t.vehiculo_id
  )
  SELECT count(*), count(*) FILTER (WHERE m.severidad = 'critica'),
         string_agg(coalesce(v.matricula || ': ', '') || m.detalle, E'\n' ORDER BY m.severidad = 'critica' DESC)
    INTO v_avisar, v_criticas, v_ejemplos
    FROM marcar m LEFT JOIN tvehiculos v ON v.id = m.vehiculo_id;

  IF p_notificar AND v_avisar > 0 THEN
    PERFORM public.crear_notificacion_gestores_flota(
      'alerta',
      '🔧 ' || v_avisar || CASE WHEN v_avisar = 1 THEN ' alerta' ELSE ' alertas' END || ' de mantenimiento'
        || CASE WHEN v_criticas > 0 THEN ' (' || v_criticas || ' críticas)' ELSE '' END,
      left(v_ejemplos, 600),
      'alertas_mantenimiento',
      NULL,
      jsonb_build_object('nuevas_o_empeoradas', v_avisar, 'criticas', v_criticas)
    );
  END IF;

  RETURN jsonb_build_object('nuevas', v_nuevas, 'resueltas', v_resueltas, 'avisadas', v_avisar,
                            'notificado', p_notificar AND v_avisar > 0);
END;
$$;

-- Orden de severidad (info < aviso < crítica)
CREATE OR REPLACE FUNCTION public.fn_rango_severidad(p TEXT)
RETURNS INT
LANGUAGE sql
IMMUTABLE
AS $$
  SELECT CASE p WHEN 'critica' THEN 3 WHEN 'aviso' THEN 2 WHEN 'info' THEN 1 END
$$;

-- ---------------------------------------------------------------------------
-- Acciones del usuario
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.fn_gestionar_alerta_mantenimiento(
  p_id UUID,
  p_accion TEXT,
  p_hasta DATE DEFAULT NULL,
  p_nota TEXT DEFAULT NULL
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_alerta talertas_mantenimiento%ROWTYPE;
  v_hoy DATE := (now() AT TIME ZONE 'Europe/Madrid')::date;
BEGIN
  IF NOT public.fn_rol_en(ARRAY['admin', 'jefe_trafico', 'jefe_mantenimiento', 'tecnico']) THEN
    RAISE EXCEPTION 'No tienes permiso para gestionar alertas de mantenimiento' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_alerta FROM talertas_mantenimiento WHERE id = p_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'La alerta no existe' USING ERRCODE = 'P0002';
  END IF;

  IF p_accion = 'nota' THEN
    UPDATE talertas_mantenimiento
       SET nota = nullif(trim(p_nota), ''), gestionada_por = auth.uid(), gestionada_at = now()
     WHERE id = p_id;
    RETURN;
  END IF;

  IF v_alerta.estado = 'resuelta' THEN
    RAISE EXCEPTION 'La alerta ya está resuelta' USING ERRCODE = '22023';
  END IF;

  IF p_accion = 'vista' THEN
    UPDATE talertas_mantenimiento
       SET estado = 'vista', pospuesta_hasta = NULL, gestionada_por = auth.uid(), gestionada_at = now()
     WHERE id = p_id;
  ELSIF p_accion = 'posponer' THEN
    IF p_hasta IS NULL OR p_hasta <= v_hoy THEN
      RAISE EXCEPTION 'La fecha de posposición debe ser posterior a hoy' USING ERRCODE = '22023';
    END IF;
    UPDATE talertas_mantenimiento
       SET estado = 'pospuesta', pospuesta_hasta = p_hasta, gestionada_por = auth.uid(), gestionada_at = now()
     WHERE id = p_id;
  ELSIF p_accion = 'reactivar' THEN
    UPDATE talertas_mantenimiento
       SET estado = 'activa', pospuesta_hasta = NULL, gestionada_por = auth.uid(), gestionada_at = now()
     WHERE id = p_id;
  ELSE
    RAISE EXCEPTION 'Acción no válida: %', p_accion USING ERRCODE = '22023';
  END IF;

  IF p_nota IS NOT NULL THEN
    UPDATE talertas_mantenimiento SET nota = nullif(trim(p_nota), '') WHERE id = p_id;
  END IF;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.fn_refrescar_alertas_mantenimiento(BOOLEAN) FROM PUBLIC, anon;
REVOKE EXECUTE ON FUNCTION public.fn_gestionar_alerta_mantenimiento(UUID, TEXT, DATE, TEXT) FROM PUBLIC, anon;
REVOKE EXECUTE ON FUNCTION public.fn_rango_severidad(TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_refrescar_alertas_mantenimiento(BOOLEAN) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.fn_gestionar_alerta_mantenimiento(UUID, TEXT, DATE, TEXT) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.fn_rango_severidad(TEXT) TO authenticated, service_role;

-- Carga inicial SIN avisos (las alertas existentes quedan marcadas como ya avisadas)
SELECT public.fn_refrescar_alertas_mantenimiento(false);
UPDATE public.talertas_mantenimiento SET notificada_severidad = severidad WHERE notificada_severidad IS NULL;

-- Ejecución diaria (05:00 UTC ≈ 06:00–07:00 en España)
SELECT cron.unschedule(jobid) FROM cron.job WHERE jobname = 'alertas-mantenimiento-diarias';
SELECT cron.schedule('alertas-mantenimiento-diarias', '0 5 * * *',
                     'SELECT public.fn_refrescar_alertas_mantenimiento(true);');
