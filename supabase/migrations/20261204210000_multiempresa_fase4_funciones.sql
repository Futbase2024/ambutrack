-- =====================================================
-- MULTIEMPRESA · Fase 4 (funciones SECURITY DEFINER, avisos, auditoría y catálogos globales)
-- Plan: docs/plans/multiempresa.md
--
-- Las funciones SECURITY DEFINER se saltan la RLS: cada RPC que recibe un id comprueba ahora
-- que el registro es de la empresa del usuario, y las de consulta filtran por empresa.
-- =====================================================

-- -----------------------------------------------------
-- 1. Utilidades
-- -----------------------------------------------------

-- Lanza 42501 si el registro (tabla, id) es de otra empresa. Sin sesión (cron) no comprueba.
create or replace function public.fn_exigir_misma_empresa(p_tabla text, p_id uuid)
returns void
language plpgsql stable security definer
set search_path to 'public'
as $$
declare
  v_empresa uuid;
begin
  if auth.uid() is null or p_id is null then
    return;
  end if;
  execute format('select empresa_id from public.%I where id = $1', p_tabla) into v_empresa using p_id;
  if v_empresa is not null and v_empresa is distinct from public.fn_mi_empresa_id() then
    raise exception 'El registro pertenece a otra empresa' using errcode = '42501';
  end if;
end;
$$;
revoke all on function public.fn_exigir_misma_empresa(text, uuid) from public, anon;
grant execute on function public.fn_exigir_misma_empresa(text, uuid) to authenticated;

-- Inserta una línea al principio del cuerpo (tras el BEGIN principal) de una función plpgsql
create or replace function public.fn_mt_inyectar_guard(p_fn regprocedure, p_guard text)
returns void
language plpgsql
set search_path to 'public'
as $$
declare
  v_def text := pg_get_functiondef(p_fn);
  v_nuevo text;
begin
  if position(p_guard in v_def) > 0 then
    return;
  end if;
  v_nuevo := regexp_replace(v_def, E'\\n(begin)[ \\t]*\\n', E'\n\\1\n  ' || p_guard || E'\n', 'i');
  if v_nuevo = v_def then
    raise exception 'No se encontró el BEGIN principal de %', p_fn;
  end if;
  execute v_nuevo;
end;
$$;

-- Reemplaza un fragmento exacto del cuerpo de una función (falla si no lo encuentra)
create or replace function public.fn_mt_reemplazar_en_funcion(p_fn regprocedure, p_buscar text, p_poner text)
returns void
language plpgsql
set search_path to 'public'
as $$
declare
  v_def text := pg_get_functiondef(p_fn);
begin
  if position(p_poner in v_def) > 0 then
    return;
  end if;
  if position(p_buscar in v_def) = 0 then
    raise exception 'Fragmento no encontrado en %: %', p_fn, left(p_buscar, 60);
  end if;
  execute replace(v_def, p_buscar, p_poner);
end;
$$;

revoke all on function public.fn_mt_inyectar_guard(regprocedure, text) from public, anon, authenticated;
revoke all on function public.fn_mt_reemplazar_en_funcion(regprocedure, text, text) from public, anon, authenticated;

-- -----------------------------------------------------
-- 2. RPC que reciben un id: guard de empresa
-- -----------------------------------------------------
select public.fn_mt_inyectar_guard(f::regprocedure, g) from (values
  ('public.fn_cerrar_incidencia_traslado_conductor(uuid)',
   'PERFORM public.fn_exigir_misma_empresa(''traslados_incidencias'', p_incidencia_id);'),
  ('public.fn_actualizar_incidencia_traslado_conductor(uuid,uuid,text)',
   'PERFORM public.fn_exigir_misma_empresa(''traslados_incidencias'', p_incidencia_id); PERFORM public.fn_exigir_misma_empresa(''tmotivos_incidencia_traslado'', p_motivo_id);'),
  ('public.fn_reportar_incidencia_traslado(uuid,uuid,uuid,text,jsonb,timestamptz)',
   'PERFORM public.fn_exigir_misma_empresa(''traslados'', p_traslado_id); PERFORM public.fn_exigir_misma_empresa(''tmotivos_incidencia_traslado'', p_motivo_id);'),
  ('public.fn_resolver_incidencia_traslado(uuid,text,text,boolean,time)',
   'PERFORM public.fn_exigir_misma_empresa(''traslados_incidencias'', p_incidencia_id);'),
  ('public.fn_entregar_solicitud_vestuario(uuid,uuid,boolean)',
   'PERFORM public.fn_exigir_misma_empresa(''solicitudes_vestuario'', p_solicitud_id); PERFORM public.fn_exigir_misma_empresa(''stock_vestuario'', p_stock_id);'),
  ('public.fn_gestionar_alerta_mantenimiento(uuid,text,date,text)',
   'PERFORM public.fn_exigir_misma_empresa(''talertas_mantenimiento'', p_id);'),
  ('public.registrar_movimiento_stock(uuid,uuid,varchar,integer,text,varchar,date,uuid)',
   'PERFORM public.fn_exigir_misma_empresa(''tvehiculos'', p_vehiculo_id);'),
  ('public.transferir_stock_a_vehiculo(uuid,uuid,numeric,text,text,timestamp)',
   'PERFORM public.fn_exigir_misma_empresa(''stock'', p_stock_id); PERFORM public.fn_exigir_misma_empresa(''tvehiculos'', p_vehiculo_id);'),
  ('public.rpc_aplicar_plantilla_equipamiento(uuid)',
   'PERFORM public.fn_exigir_misma_empresa(''plantillas_equipamiento'', p_plantilla_id);'),
  ('public.reenviar_aviso_averia(uuid)',
   'PERFORM public.fn_exigir_misma_empresa(''incidencias_vehiculos'', p_incidencia_id);'),
  ('public.fn_notificar_conductor(uuid,text,text)',
   'PERFORM public.fn_exigir_misma_empresa(''tpersonal'', p_personal_id);')
) as v(f, g);

-- -----------------------------------------------------
-- 3. Consultas y destinatarios: filtro por empresa
-- -----------------------------------------------------
select public.fn_mt_reemplazar_en_funcion(f::regprocedure, b, p) from (values
  ('public.fn_catalogo_vestuario()',
   'WHERE sv.activo AND auth.uid() IS NOT NULL',
   'WHERE sv.activo AND auth.uid() IS NOT NULL AND sv.empresa_id = public.fn_mi_empresa_id()'),
  ('public.fn_fichajes_conductores(uuid[],timestamptz,timestamptz)',
   'AND COALESCE(r.activo, TRUE)',
   'AND COALESCE(r.activo, TRUE) AND r.empresa_id = public.fn_mi_empresa_id()'),
  ('public.fn_ocupacion_vehiculo(uuid)',
   'WHERE r.fecha_hora > now() - interval ''36 hours''',
   'WHERE r.fecha_hora > now() - interval ''36 hours'' AND r.empresa_id = public.fn_mi_empresa_id()'),
  ('public.fn_entregar_solicitud_vestuario(uuid,uuid,boolean)',
   'WHERE upper(sv.prenda) = upper(v_antigua.prenda)',
   'WHERE sv.empresa_id = s.empresa_id AND upper(sv.prenda) = upper(v_antigua.prenda)'),
  ('public.reenviar_aviso_averia(uuid)',
   'and u.id <> auth.uid();',
   'and u.id <> auth.uid() and u.empresa_id = v_inc.empresa_id;'),
  ('public.fn_inicios_turno_after_insert()',
   '(NEW.empresa_id IS NULL OR u.empresa_id IS NULL OR u.empresa_id = NEW.empresa_id)',
   'u.empresa_id = NEW.empresa_id'),
  ('public.fn_solicitudes_vestuario_notificar()',
   '(NEW.empresa_id IS NULL OR u.empresa_id IS NULL OR u.empresa_id = NEW.empresa_id)',
   'u.empresa_id = NEW.empresa_id'),
  ('public.fn_incidencia_traslado_avisar_coordinacion(uuid,text,text,text,uuid)',
   '(p_empresa_id IS NULL OR u.empresa_id IS NULL OR u.empresa_id = p_empresa_id)',
   'u.empresa_id = p_empresa_id')
) as v(f, b, p);

-- Historial de un registro: solo auditoría de la propia empresa
do $$
declare
  v_def text := pg_get_functiondef('public.fn_historial_registro(text,text,integer)'::regprocedure);
  v_nuevo text;
begin
  if position('a.empresa_id = public.fn_mi_empresa_id()' in v_def) = 0 then
    v_nuevo := regexp_replace(v_def, 'AND \(a\.empresa_id IS NULL.*?IS NULL\)', 'AND a.empresa_id = public.fn_mi_empresa_id()');
    if v_nuevo = v_def then
      raise exception 'No se pudo ajustar fn_historial_registro';
    end if;
    execute v_nuevo;
  end if;
end;
$$;

-- Alertas de caducidad: la vista es security_invoker; la función pasa a invoker para respetar la RLS
alter function public.obtener_alertas_activas(uuid, integer, integer, integer, integer, boolean) security invoker;
alter function public.obtener_alertas_criticas(uuid) security invoker;
alter function public.obtener_resumen_alertas(uuid, integer, integer, integer, integer) security invoker;

-- Sustituida por la Edge Function login-dni; exponía el email de cualquier DNI sin sesión
revoke execute on function public.get_email_by_dni(text) from public, anon, authenticated;

-- -----------------------------------------------------
-- 4. Avisos a gestores de flota: solo de la empresa afectada
-- -----------------------------------------------------
drop function if exists public.crear_notificacion_gestores_flota(text, text, text, text, text, jsonb, uuid);
create or replace function public.crear_notificacion_gestores_flota(
  p_tipo text, p_titulo text, p_mensaje text,
  p_entidad_tipo text default null, p_entidad_id text default null, p_metadata jsonb default '{}'::jsonb,
  p_excluir_usuario_id uuid default null, p_empresa_id uuid default null)
returns void
language plpgsql security definer
set search_path to 'public'
as $$
declare
  v_usuario record;
  v_empresa uuid := coalesce(p_empresa_id, public.fn_mi_empresa_id());
begin
  if v_empresa is null then
    raise notice 'crear_notificacion_gestores_flota: sin empresa, no se notifica';
    return;
  end if;
  for v_usuario in
    select id from public.usuarios
     where activo = true
       and rol in ('admin', 'jefe_mantenimiento')
       and empresa_id = v_empresa
       and (p_excluir_usuario_id is null or id <> p_excluir_usuario_id)
  loop
    if p_tipo = 'incidencia_vehiculo_reportada' and p_entidad_id is not null and exists (
      select 1 from public.tnotificaciones n
       where n.usuario_destino_id = v_usuario.id and n.tipo = p_tipo and n.entidad_id = p_entidad_id
    ) then
      continue;
    end if;
    insert into public.tnotificaciones (
      empresa_id, usuario_destino_id, tipo, titulo, mensaje, entidad_tipo, entidad_id,
      metadata, leida, fecha_lectura, created_at
    ) values (
      v_empresa, v_usuario.id, p_tipo, p_titulo, p_mensaje, p_entidad_tipo, p_entidad_id,
      p_metadata, false, null, now()
    );
  end loop;
end;
$$;
revoke all on function public.crear_notificacion_gestores_flota(text, text, text, text, text, jsonb, uuid, uuid) from public, anon;
grant execute on function public.crear_notificacion_gestores_flota(text, text, text, text, text, jsonb, uuid, uuid) to authenticated;

create or replace function public.fn_notificar_nueva_averia()
returns trigger
language plpgsql security definer
set search_path to 'public'
as $$
declare
  c record;
begin
  select * into c from public.fn_aviso_averia_contenido(new);
  perform public.crear_notificacion_gestores_flota(
    'incidencia_vehiculo_reportada', c.titulo, c.mensaje, 'incidencia_vehiculo', new.id::text,
    c.metadata, coalesce(auth.uid(), new.reportado_por), new.empresa_id
  );
  return new;
exception when others then
  raise warning 'fn_notificar_nueva_averia: no se pudo notificar la avería %: %', new.id, sqlerrm;
  return new;
end;
$$;

-- Cron de alertas de mantenimiento: un aviso por empresa (antes uno global con matrículas de todas)
create or replace function public.fn_refrescar_alertas_mantenimiento(p_notificar boolean default true)
returns jsonb
language plpgsql security definer
set search_path to 'public'
as $function$
DECLARE
  v_hoy DATE := (now() AT TIME ZONE 'Europe/Madrid')::date;
  v_nuevas INT;
  v_resueltas INT;
  v_avisar INT := 0;
  v_total INT := 0;
  v_criticas INT := 0;
  v_ejemplos TEXT;
  v_emp UUID;
BEGIN
  IF auth.uid() IS NOT NULL
     AND NOT public.fn_rol_en(ARRAY['admin', 'jefe_trafico', 'jefe_mantenimiento', 'tecnico']) THEN
    RAISE EXCEPTION 'No tienes permiso para actualizar las alertas de mantenimiento' USING ERRCODE = '42501';
  END IF;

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

  INSERT INTO talertas_mantenimiento (clave, empresa_id, tipo, severidad, vehiculo_id, entidad_id, detalle,
                                      es_plazo, dias, fecha_limite, datos)
  SELECT a.clave, a.empresa_id, a.tipo, a.severidad, a.vehiculo_id, a.entidad_id, a.detalle,
         a.es_plazo, a.dias, a.fecha_limite, a.datos
    FROM _alertas_actuales a
   WHERE NOT EXISTS (SELECT 1 FROM talertas_mantenimiento t WHERE t.clave = a.clave);
  GET DIAGNOSTICS v_nuevas = ROW_COUNT;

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

  UPDATE talertas_mantenimiento t
     SET estado = 'resuelta', resuelta_at = now(), pospuesta_hasta = NULL
   WHERE t.estado <> 'resuelta'
     AND NOT EXISTS (SELECT 1 FROM _alertas_actuales a WHERE a.clave = t.clave);
  GET DIAGNOSTICS v_resueltas = ROW_COUNT;

  FOR v_emp IN
    SELECT DISTINCT t.empresa_id FROM talertas_mantenimiento t
     WHERE t.estado = 'activa' AND t.severidad IN ('aviso', 'critica')
       AND public.fn_rango_severidad(t.severidad) > coalesce(public.fn_rango_severidad(t.notificada_severidad), 0)
  LOOP
    WITH marcar AS (
      UPDATE talertas_mantenimiento t
         SET notificada_severidad = t.severidad
       WHERE t.estado = 'activa'
         AND t.empresa_id = v_emp
         AND t.severidad IN ('aviso', 'critica')
         AND public.fn_rango_severidad(t.severidad) > coalesce(public.fn_rango_severidad(t.notificada_severidad), 0)
      RETURNING t.severidad, t.detalle, t.vehiculo_id
    )
    SELECT count(*), count(*) FILTER (WHERE m.severidad = 'critica'),
           string_agg(coalesce(v.matricula || ': ', '') || m.detalle, E'\n' ORDER BY m.severidad = 'critica' DESC)
      INTO v_avisar, v_criticas, v_ejemplos
      FROM marcar m LEFT JOIN tvehiculos v ON v.id = m.vehiculo_id;

    v_total := v_total + v_avisar;

    IF p_notificar AND v_avisar > 0 THEN
      PERFORM public.crear_notificacion_gestores_flota(
        'alerta',
        '🔧 ' || v_avisar || CASE WHEN v_avisar = 1 THEN ' alerta' ELSE ' alertas' END || ' de mantenimiento'
          || CASE WHEN v_criticas > 0 THEN ' (' || v_criticas || ' críticas)' ELSE '' END,
        left(v_ejemplos, 600),
        'alertas_mantenimiento',
        NULL,
        jsonb_build_object('nuevas_o_empeoradas', v_avisar, 'criticas', v_criticas),
        NULL,
        v_emp
      );
    END IF;
  END LOOP;

  RETURN jsonb_build_object('nuevas', v_nuevas, 'resueltas', v_resueltas, 'avisadas', v_total,
                            'notificado', p_notificar AND v_total > 0);
END;
$function$;

-- -----------------------------------------------------
-- 5. Auditoría por empresa
-- -----------------------------------------------------
update public.audit_log set empresa_id = '00000000-0000-0000-0000-000000000001' where empresa_id is null;
select public.fn_mt_cerrar_tabla('audit_log', false);

-- -----------------------------------------------------
-- 6. Catálogos globales: cualquiera con permiso puede añadir; solo el superadmin modifica o borra
-- -----------------------------------------------------
do $$
declare
  t text;
begin
  foreach t in array array['tcomunidades', 'tprovincias', 'tpoblaciones', 'tespecialidades', 'tipos_vehiculo',
    'tcategorias_vehiculo', 'categorias_equipamiento', 'equipamiento_reglamentario_vehiculo', 'productos',
    'ambutrack_tipos_documento_vehiculo', 'roles']
  loop
    execute format('drop policy if exists p_global_update on public.%I', t);
    execute format('drop policy if exists p_global_delete on public.%I', t);
    execute format('create policy p_global_update on public.%I as restrictive for update to public
                    using ((select public.fn_es_superadmin())) with check ((select public.fn_es_superadmin()))', t);
    execute format('create policy p_global_delete on public.%I as restrictive for delete to public
                    using ((select public.fn_es_superadmin()))', t);
  end loop;
end;
$$;
