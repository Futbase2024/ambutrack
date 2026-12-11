-- Parámetros configurables por empresa (empresas.configuracion) y umbral de oxígeno configurable
-- Auditoría 3.7 + pendiente del plan reposicion_pedido_y_oxigeno.md

-- ---------------------------------------------------------------- Parámetros
-- Valores por defecto; la empresa solo guarda los que cambia
create or replace function public.fn_parametros_por_defecto()
returns jsonb
language sql
immutable
set search_path to 'public'
as $$
  select jsonb_build_object(
    'oxigeno_umbral_bajo_pct', 25,
    'oxigeno_umbral_medio_pct', 50
  );
$$;

-- Parámetros efectivos de una empresa (defectos + guardados)
create or replace function public.fn_parametros_empresa_de(p_empresa_id uuid)
returns jsonb
language sql
stable
security definer
set search_path to 'public'
as $$
  select fn_parametros_por_defecto()
         || coalesce((select e.configuracion -> 'parametros' from empresas e where e.id = p_empresa_id), '{}'::jsonb);
$$;

-- Parámetros de la empresa del usuario
create or replace function public.fn_parametros_empresa()
returns jsonb
language plpgsql
stable
security definer
set search_path to 'public'
as $$
begin
  if auth.uid() is null or fn_rol_actual() is null then
    raise exception 'Permiso denegado' using errcode = '42501';
  end if;
  return fn_parametros_empresa_de(fn_mi_empresa_id());
end;
$$;

-- Guarda parámetros (solo admin). Valida claves conocidas, enteros y rangos
create or replace function public.fn_guardar_parametros_empresa(p_parametros jsonb)
returns jsonb
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_empresa uuid := fn_mi_empresa_id();
  v_clave   text;
  v_nuevos  jsonb;
  v_bajo    integer;
  v_medio   integer;
begin
  if coalesce(fn_rol_en(array['admin']), false) = false then
    raise exception 'Permiso denegado: solo administración' using errcode = '42501';
  end if;
  if p_parametros is null or jsonb_typeof(p_parametros) <> 'object' then
    raise exception 'Parámetros no válidos' using errcode = '22023';
  end if;
  for v_clave in select jsonb_object_keys(p_parametros) loop
    if not (fn_parametros_por_defecto() ? v_clave) then
      raise exception 'Parámetro desconocido: %', v_clave using errcode = '22023';
    end if;
    if jsonb_typeof(p_parametros -> v_clave) <> 'number'
       or (p_parametros ->> v_clave)::numeric <> trunc((p_parametros ->> v_clave)::numeric) then
      raise exception 'El parámetro % debe ser un número entero', v_clave using errcode = '22023';
    end if;
  end loop;

  v_nuevos := fn_parametros_empresa_de(v_empresa) || p_parametros;
  v_bajo := (v_nuevos ->> 'oxigeno_umbral_bajo_pct')::integer;
  v_medio := (v_nuevos ->> 'oxigeno_umbral_medio_pct')::integer;
  if v_bajo < 5 or v_bajo > 90 then
    raise exception 'El umbral de oxígeno bajo debe estar entre 5 y 90 %%' using errcode = '22023';
  end if;
  if v_medio <= v_bajo or v_medio > 95 then
    raise exception 'El umbral de aviso debe ser mayor que el de oxígeno bajo y como mucho 95 %%' using errcode = '22023';
  end if;

  update empresas
     set configuracion = jsonb_set(coalesce(configuracion, '{}'::jsonb), '{parametros}',
                                   coalesce(configuracion -> 'parametros', '{}'::jsonb) || p_parametros),
         updated_at = now()
   where id = v_empresa;
  return fn_parametros_empresa_de(v_empresa);
end;
$$;

-- Umbral de oxígeno bajo de una empresa
create or replace function public.fn_oxigeno_umbral_bajo(p_empresa_id uuid)
returns integer
language sql
stable
security definer
set search_path to 'public'
as $$
  select (fn_parametros_empresa_de(p_empresa_id) ->> 'oxigeno_umbral_bajo_pct')::integer;
$$;

-- ---------------------------------------------------------------- Estado de oxígeno con umbrales
drop function if exists public.fn_estado_oxigeno(uuid);
create function public.fn_estado_oxigeno(p_vehiculo_id uuid)
returns table (
  stock_vehiculo_id uuid,
  producto_id uuid,
  producto_nombre text,
  posicion integer,
  nivel_pct integer,
  registrado_at timestamptz,
  registrado_por_nombre text,
  umbral_bajo_pct integer,
  umbral_medio_pct integer
)
language plpgsql
stable
security definer
set search_path to 'public'
as $$
#variable_conflict use_column
declare
  v_par jsonb;
begin
  perform fn_exigir_misma_empresa('tvehiculos', p_vehiculo_id);
  if auth.uid() is null or fn_rol_actual() is null then
    raise exception 'Permiso denegado' using errcode = '42501';
  end if;
  v_par := fn_parametros_empresa_de((select v.empresa_id from tvehiculos v where v.id = p_vehiculo_id));
  return query
  select sv.id, p.id, upper(p.nombre)::text, g.pos::integer, l.nivel_pct::integer, l.created_at,
         coalesce(
           (select nullif(upper(btrim(coalesce(tp.nombre, '') || ' ' || coalesce(tp.apellidos, ''))), '')
              from tpersonal tp where tp.usuario_id = l.registrado_por limit 1),
           (select nullif(upper(btrim(coalesce(u.nombre, '') || ' ' || coalesce(u.apellidos, ''))), '')
              from usuarios u where u.id = l.registrado_por)
         )::text,
         (v_par ->> 'oxigeno_umbral_bajo_pct')::integer,
         (v_par ->> 'oxigeno_umbral_medio_pct')::integer
    from stock_vehiculo sv
    join productos p on p.id = sv.producto_id
    cross join lateral generate_series(1, least(greatest(sv.cantidad_actual, 1), 20)) as g(pos)
    left join lateral (
      select lo.nivel_pct, lo.created_at, lo.registrado_por
        from lecturas_oxigeno lo
       where lo.stock_vehiculo_id = sv.id and lo.posicion = g.pos
       order by lo.created_at desc
       limit 1
    ) l on true
   where sv.vehiculo_id = p_vehiculo_id
     and not sv.excluido
     and p.categoria::text = 'GASES_MEDICINALES'
     and p.nombre ilike 'BOTELLA%'
   order by p.nombre, sv.id, g.pos;
end;
$$;

drop function if exists public.fn_estado_oxigeno_flota();
create function public.fn_estado_oxigeno_flota()
returns table (
  vehiculo_id uuid,
  matricula text,
  numero_interno text,
  stock_vehiculo_id uuid,
  producto_id uuid,
  producto_nombre text,
  posicion integer,
  nivel_pct integer,
  registrado_at timestamptz,
  registrado_por_nombre text,
  umbral_bajo_pct integer,
  umbral_medio_pct integer
)
language plpgsql
stable
security definer
set search_path to 'public'
as $$
#variable_conflict use_column
declare
  v_par jsonb;
begin
  if auth.uid() is null or fn_rol_actual() is null then
    raise exception 'Permiso denegado' using errcode = '42501';
  end if;
  v_par := fn_parametros_empresa_de(fn_mi_empresa_id());
  return query
  select v.id, v.matricula::text, v.numero_interno::text,
         sv.id, p.id, upper(p.nombre)::text, g.pos::integer, l.nivel_pct::integer, l.created_at,
         coalesce(
           (select nullif(upper(btrim(coalesce(tp.nombre, '') || ' ' || coalesce(tp.apellidos, ''))), '')
              from tpersonal tp where tp.usuario_id = l.registrado_por limit 1),
           (select nullif(upper(btrim(coalesce(u.nombre, '') || ' ' || coalesce(u.apellidos, ''))), '')
              from usuarios u where u.id = l.registrado_por)
         )::text,
         (v_par ->> 'oxigeno_umbral_bajo_pct')::integer,
         (v_par ->> 'oxigeno_umbral_medio_pct')::integer
    from tvehiculos v
    join stock_vehiculo sv on sv.vehiculo_id = v.id
    join productos p on p.id = sv.producto_id
    cross join lateral generate_series(1, least(greatest(sv.cantidad_actual, 1), 20)) as g(pos)
    left join lateral (
      select lo.nivel_pct, lo.created_at, lo.registrado_por
        from lecturas_oxigeno lo
       where lo.stock_vehiculo_id = sv.id and lo.posicion = g.pos
       order by lo.created_at desc
       limit 1
    ) l on true
   where v.empresa_id = (select fn_mi_empresa_id())
     and coalesce(v.activo, true)
     and not sv.excluido
     and p.categoria::text = 'GASES_MEDICINALES'
     and p.nombre ilike 'BOTELLA%'
   order by v.matricula, p.nombre, sv.id, g.pos;
end;
$$;

-- ---------------------------------------------------------------- Registrar con el umbral de la empresa
create or replace function public.fn_registrar_oxigeno(p_vehiculo_id uuid, p_lecturas jsonb)
returns json
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  c_umbral   integer;
  v_l        jsonb;
  v_sv       stock_vehiculo%rowtype;
  v_pos      integer;
  v_nivel    integer;
  v_n        integer := 0;
  v_bajo     record;
  v_id       uuid;
  v_creadas  jsonb := '[]'::jsonb;
  v_omitidas jsonb := '[]'::jsonb;
  v_bajas    jsonb := '[]'::jsonb;
begin
  perform fn_exigir_misma_empresa('tvehiculos', p_vehiculo_id);
  if auth.uid() is null or fn_rol_actual() is null then
    raise exception 'Permiso denegado' using errcode = '42501';
  end if;
  c_umbral := fn_oxigeno_umbral_bajo((select v.empresa_id from tvehiculos v where v.id = p_vehiculo_id));
  if p_lecturas is null or jsonb_typeof(p_lecturas) <> 'array' or jsonb_array_length(p_lecturas) = 0 then
    raise exception 'No hay lecturas' using errcode = '22023';
  end if;
  if (select count(*) from jsonb_array_elements(p_lecturas))
     <> (select count(distinct (e ->> 'stock_vehiculo_id') || '#' || (e ->> 'posicion'))
           from jsonb_array_elements(p_lecturas) e) then
    raise exception 'Hay botellas repetidas en las lecturas' using errcode = '22023';
  end if;

  for v_l in select * from jsonb_array_elements(p_lecturas) loop
    select * into v_sv from stock_vehiculo where id = nullif(v_l ->> 'stock_vehiculo_id', '')::uuid;
    if not found or v_sv.vehiculo_id <> p_vehiculo_id then
      raise exception 'La botella no pertenece a este vehículo' using errcode = '22023';
    end if;
    if not exists (select 1 from productos p where p.id = v_sv.producto_id
                    and p.categoria::text = 'GASES_MEDICINALES' and p.nombre ilike 'BOTELLA%') then
      raise exception 'El material no es una botella de gas medicinal' using errcode = '22023';
    end if;
    v_pos := (v_l ->> 'posicion')::integer;
    v_nivel := (v_l ->> 'nivel_pct')::integer;
    if v_pos is null or v_pos < 1 or v_pos > least(greatest(v_sv.cantidad_actual, 1), 20) then
      raise exception 'Posición de botella no válida: %', v_pos using errcode = '22023';
    end if;
    if v_nivel is null or v_nivel < 0 or v_nivel > 100 then
      raise exception 'Nivel no válido: %', v_nivel using errcode = '22023';
    end if;

    insert into lecturas_oxigeno (vehiculo_id, stock_vehiculo_id, producto_id, posicion, nivel_pct)
    values (p_vehiculo_id, v_sv.id, v_sv.producto_id, v_pos, v_nivel);
    v_n := v_n + 1;
    if v_nivel <= c_umbral then
      v_bajas := v_bajas || jsonb_build_object('producto_id', v_sv.producto_id, 'sv_id', v_sv.id,
                                               'posicion', v_pos, 'nivel', v_nivel);
    end if;
  end loop;

  for v_bajo in
    select b.producto_id, upper(p.nombre) as nombre, count(*)::integer as botellas,
           string_agg('n.º ' || b.posicion || ' al ' || b.nivel || ' %', ', ' order by b.posicion) as detalle,
           min(b.sv_id::text)::uuid as sv_id
      from jsonb_to_recordset(v_bajas) as b(producto_id uuid, sv_id uuid, posicion integer, nivel integer)
      join productos p on p.id = b.producto_id
     group by b.producto_id, p.nombre
  loop
    if exists (select 1 from solicitudes_reposicion
                where vehiculo_id = p_vehiculo_id and producto_id = v_bajo.producto_id and estado = 'pendiente') then
      v_omitidas := v_omitidas || jsonb_build_object('producto', v_bajo.nombre,
                                                     'motivo', 'Ya hay una solicitud pendiente');
      continue;
    end if;
    insert into solicitudes_reposicion (vehiculo_id, producto_id, stock_vehiculo_id, cantidad, causa, observaciones)
    values (p_vehiculo_id, v_bajo.producto_id, v_bajo.sv_id, v_bajo.botellas, 'oxigeno_bajo',
            'Nivel bajo: ' || v_bajo.detalle)
    returning id into v_id;
    perform crear_notificacion_farmacia(
      'reposicion_solicitada',
      'Oxígeno bajo',
      fn_sr_descripcion(v_id) || ' · ' || v_bajo.detalle,
      'solicitud_reposicion',
      v_id::text,
      jsonb_build_object('vehiculo_id', p_vehiculo_id, 'producto_id', v_bajo.producto_id, 'causa', 'oxigeno_bajo'),
      auth.uid()
    );
    v_creadas := v_creadas || jsonb_build_object('id', v_id, 'producto', v_bajo.nombre, 'cantidad', v_bajo.botellas);
  end loop;

  return json_build_object('lecturas', v_n, 'umbral', c_umbral, 'creadas', v_creadas, 'omitidas', v_omitidas);
end;
$$;

revoke all on function public.fn_parametros_empresa_de(uuid) from public, anon, authenticated;
revoke all on function public.fn_oxigeno_umbral_bajo(uuid) from public, anon, authenticated;
revoke all on function public.fn_parametros_empresa() from public, anon;
revoke all on function public.fn_guardar_parametros_empresa(jsonb) from public, anon;
revoke all on function public.fn_estado_oxigeno(uuid) from public, anon;
revoke all on function public.fn_estado_oxigeno_flota() from public, anon;
grant execute on function public.fn_parametros_empresa() to authenticated;
grant execute on function public.fn_guardar_parametros_empresa(jsonb) to authenticated;
grant execute on function public.fn_estado_oxigeno(uuid) to authenticated;
grant execute on function public.fn_estado_oxigeno_flota() to authenticated;
