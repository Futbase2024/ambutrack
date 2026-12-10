-- =============================================================================
-- Jefe de Mantenimiento · móvil v2 (diseño Stitch)
--   1. Franja de indisponibilidad + aviso a tráfico en tmantenimientos y titv_revisiones
--   2. fn_jm_programar_cita: crea la cita (revisión, reparación o ITV) y avisa a tráfico
--   3. fn_jm_agenda: calendario unificado de mantenimientos e ITV
--   4. fn_jm_historial_incidencia: línea de tiempo de estados (desde audit_log)
-- =============================================================================

-- ---------------------------------------------------------------------------
-- Control de rol (admin o jefe de mantenimiento) → devuelve la empresa
-- ---------------------------------------------------------------------------
create or replace function public.fn_jm_exigir_rol()
returns uuid
language plpgsql stable security definer
set search_path to 'public'
as $$
declare
  v_empresa uuid := public.fn_mi_empresa_id();
begin
  if v_empresa is null or not public.fn_rol_en(array['admin', 'jefe_mantenimiento']) then
    raise exception 'Solo el jefe de mantenimiento o un administrador puede hacer esto' using errcode = '42501';
  end if;
  return v_empresa;
end;
$$;

-- ---------------------------------------------------------------------------
-- 1. Franja en la que el vehículo no estará disponible + marca de aviso a tráfico
-- ---------------------------------------------------------------------------
alter table public.tmantenimientos
  add column if not exists no_disponible_desde timestamptz,
  add column if not exists no_disponible_hasta timestamptz,
  add column if not exists aviso_trafico_at timestamptz;

alter table public.titv_revisiones
  add column if not exists no_disponible_desde timestamptz,
  add column if not exists no_disponible_hasta timestamptz,
  add column if not exists aviso_trafico_at timestamptz;

-- ---------------------------------------------------------------------------
-- 2. Programar cita
--    p_tipo: 'revision' → tmantenimientos (completo)
--            'reparacion' → tmantenimientos (especial)
--            'itv' → titv_revisiones (pendiente)
-- ---------------------------------------------------------------------------
create or replace function public.fn_jm_programar_cita(
  p_vehiculo_id uuid,
  p_tipo text,
  p_inicio timestamptz,
  p_fin timestamptz,
  p_taller_id uuid default null,
  p_lugar text default null,
  p_descripcion text default null,
  p_avisar_trafico boolean default true
)
returns uuid
language plpgsql security definer
set search_path to 'public'
as $$
declare
  v_empresa uuid := public.fn_jm_exigir_rol();
  v_id uuid;
  v_veh record;
  v_lugar text;
  v_titulo text;
  v_fecha date := (p_inicio at time zone 'Europe/Madrid')::date;
  v_tipo_txt text;
  v_mensaje text;
  v_u record;
begin
  if p_tipo not in ('revision', 'reparacion', 'itv') then
    raise exception 'Tipo de cita no válido: %', p_tipo using errcode = '22023';
  end if;
  if p_fin <= p_inicio then
    raise exception 'La hora de fin debe ser posterior a la de inicio' using errcode = '22023';
  end if;

  select id, matricula, coalesce(numero_interno, '') as numero, coalesce(km_actual, 0) as km
    into v_veh
    from public.tvehiculos
   where id = p_vehiculo_id and empresa_id = v_empresa;
  if not found then
    raise exception 'Vehículo no encontrado' using errcode = 'P0002';
  end if;

  v_lugar := coalesce(nullif(trim(p_lugar), ''),
                      (select t.nombre from public.ttalleres t where t.id = p_taller_id and t.empresa_id = v_empresa));

  if p_tipo = 'itv' then
    insert into public.titv_revisiones (
      empresa_id, vehiculo_id, tipo, fecha, estado, resultado, estacion, taller_id, observaciones,
      no_disponible_desde, no_disponible_hasta, created_by
    ) values (
      v_empresa, p_vehiculo_id, 'itv', v_fecha, 'pendiente', 'pendiente', v_lugar, p_taller_id, p_descripcion,
      p_inicio, p_fin, auth.uid()
    ) returning id into v_id;
    v_tipo_txt := 'ITV';
  else
    insert into public.tmantenimientos (
      empresa_id, vehiculo_id, fecha, fecha_programada, km_vehiculo, costo_total, tipo_mantenimiento, descripcion,
      taller, taller_id, estado, no_disponible_desde, no_disponible_hasta, created_by
    ) values (
      v_empresa, p_vehiculo_id, v_fecha, v_fecha, v_veh.km, 0,
      case when p_tipo = 'revision' then 'completo' else 'especial' end,
      coalesce(nullif(trim(p_descripcion), ''),
               case when p_tipo = 'revision' then 'Revisión programada' else 'Reparación en taller' end),
      v_lugar, p_taller_id, 'programado', p_inicio, p_fin, auth.uid()
    ) returning id into v_id;
    v_tipo_txt := case when p_tipo = 'revision' then 'Revisión' else 'Reparación' end;
  end if;

  if p_avisar_trafico then
    v_titulo := 'Vehículo no disponible: ' || v_veh.matricula;
    v_mensaje := format('%s de %s%s el %s de %s a %s%s.',
      v_tipo_txt, v_veh.matricula,
      case when v_veh.numero <> '' then ' (' || v_veh.numero || ')' else '' end,
      to_char(p_inicio at time zone 'Europe/Madrid', 'DD/MM/YYYY'),
      to_char(p_inicio at time zone 'Europe/Madrid', 'HH24:MI'),
      to_char(p_fin at time zone 'Europe/Madrid', 'HH24:MI'),
      case when v_lugar is not null then ' · ' || v_lugar else '' end);

    for v_u in
      select id from public.usuarios
       where activo = true and empresa_id = v_empresa
         and public.fn_usuario_tiene_rol(id, array['jefe_trafico'])
    loop
      insert into public.tnotificaciones (
        empresa_id, usuario_destino_id, tipo, titulo, mensaje, entidad_tipo, entidad_id, metadata, leida, created_at
      ) values (
        v_empresa, v_u.id, 'alerta', v_titulo, v_mensaje,
        case when p_tipo = 'itv' then 'itv_revision' else 'mantenimiento' end, v_id::text,
        jsonb_build_object('vehiculo_id', p_vehiculo_id, 'desde', p_inicio, 'hasta', p_fin, 'tipo', p_tipo),
        false, now()
      );
    end loop;

    if p_tipo = 'itv' then
      update public.titv_revisiones set aviso_trafico_at = now() where id = v_id;
    else
      update public.tmantenimientos set aviso_trafico_at = now() where id = v_id;
    end if;
  end if;

  return v_id;
end;
$$;

-- ---------------------------------------------------------------------------
-- 3. Agenda unificada (mantenimientos programados/en curso + ITV pendientes)
-- ---------------------------------------------------------------------------
create or replace function public.fn_jm_agenda(p_desde date, p_hasta date)
returns table (
  id uuid,
  origen text,          -- 'mantenimiento' | 'itv'
  tipo text,            -- 'revision' | 'reparacion' | 'itv'
  estado text,
  vehiculo_id uuid,
  matricula text,
  numero_interno text,
  fecha date,
  inicio timestamptz,
  fin timestamptz,
  lugar text,
  descripcion text,
  aviso_trafico_at timestamptz
)
language plpgsql stable security definer
set search_path to 'public'
as $$
declare
  v_empresa uuid := public.fn_jm_exigir_rol();
begin
  return query
  select m.id, 'mantenimiento'::text,
         case when m.tipo_mantenimiento in ('especial', 'urgente') then 'reparacion' else 'revision' end,
         m.estado, m.vehiculo_id, v.matricula, v.numero_interno,
         coalesce(m.fecha_programada, m.fecha), m.no_disponible_desde, m.no_disponible_hasta,
         m.taller, m.descripcion, m.aviso_trafico_at
    from public.tmantenimientos m
    join public.tvehiculos v on v.id = m.vehiculo_id
   where m.empresa_id = v_empresa
     and m.estado in ('programado', 'en_proceso')
     and coalesce(m.fecha_programada, m.fecha) between p_desde and p_hasta
  union all
  select i.id, 'itv'::text, 'itv'::text, i.estado, i.vehiculo_id, v.matricula, v.numero_interno,
         i.fecha, i.no_disponible_desde, i.no_disponible_hasta,
         coalesce(i.estacion, i.taller), i.observaciones, i.aviso_trafico_at
    from public.titv_revisiones i
    join public.tvehiculos v on v.id = i.vehiculo_id
   where i.empresa_id = v_empresa
     and i.estado = 'pendiente'
     and i.fecha between p_desde and p_hasta
  order by 8, 9 nulls last;
end;
$$;

-- ---------------------------------------------------------------------------
-- 4. Línea de tiempo de una incidencia (cambios de estado en audit_log)
-- ---------------------------------------------------------------------------
create or replace function public.fn_jm_historial_incidencia(p_incidencia_id uuid)
returns table (estado text, fecha timestamptz, usuario_nombre text)
language plpgsql stable security definer
set search_path to 'public'
as $$
declare
  v_empresa uuid := public.fn_jm_exigir_rol();
  v_inc record;
begin
  select i.estado, i.fecha_reporte, i.reportado_por_nombre, i.empresa_id
    into v_inc
    from public.incidencias_vehiculos i
   where i.id = p_incidencia_id;
  if not found or v_inc.empresa_id <> v_empresa then
    raise exception 'Incidencia no encontrada' using errcode = 'P0002';
  end if;

  return query
  select 'reportada'::text, v_inc.fecha_reporte, upper(coalesce(v_inc.reportado_por_nombre, ''))
  union all
  select a.datos_despues ->> 'estado', a.created_at,
         upper(coalesce(nullif(trim(coalesce(u.nombre, '') || ' ' || coalesce(u.apellidos, '')), ''), a.usuario_email, ''))
    from public.audit_log a
    left join public.usuarios u on u.id = a.usuario_id
   where a.tabla = 'incidencias_vehiculos'
     and a.registro_id = p_incidencia_id::text
     and a.accion = 'UPDATE'
     and (a.datos_antes ->> 'estado') is distinct from (a.datos_despues ->> 'estado')
  order by 2;
end;
$$;

-- ---------------------------------------------------------------------------
-- Permisos
-- ---------------------------------------------------------------------------
do $$
declare f text;
begin
  foreach f in array array[
    'fn_jm_programar_cita(uuid, text, timestamptz, timestamptz, uuid, text, text, boolean)',
    'fn_jm_agenda(date, date)',
    'fn_jm_historial_incidencia(uuid)']
  loop
    execute format('revoke all on function public.%s from public, anon', f);
    execute format('grant execute on function public.%s to authenticated', f);
  end loop;
end
$$;

revoke all on function public.fn_jm_exigir_rol() from public, anon, authenticated;
