-- Oxígeno: nombre de quien registra desde tpersonal (respaldo usuarios) y orden estable de lecturas
alter table public.lecturas_oxigeno alter column created_at set default clock_timestamp();

create or replace function public.fn_estado_oxigeno(p_vehiculo_id uuid)
returns table (
  stock_vehiculo_id uuid,
  producto_id uuid,
  producto_nombre text,
  posicion integer,
  nivel_pct integer,
  registrado_at timestamptz,
  registrado_por_nombre text
)
language plpgsql
stable
security definer
set search_path to 'public'
as $$
#variable_conflict use_column
begin
  perform fn_exigir_misma_empresa('tvehiculos', p_vehiculo_id);
  if auth.uid() is null or fn_rol_actual() is null then
    raise exception 'Permiso denegado' using errcode = '42501';
  end if;
  return query
  select sv.id, p.id, upper(p.nombre)::text, g.pos::integer, l.nivel_pct::integer, l.created_at,
         coalesce(
           (select nullif(upper(btrim(coalesce(tp.nombre, '') || ' ' || coalesce(tp.apellidos, ''))), '')
              from tpersonal tp where tp.usuario_id = l.registrado_por limit 1),
           (select nullif(upper(btrim(coalesce(u.nombre, '') || ' ' || coalesce(u.apellidos, ''))), '')
              from usuarios u where u.id = l.registrado_por)
         )::text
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

-- Registra niveles y pide reposición de las botellas al 25 % o menos
-- p_lecturas: [{"stock_vehiculo_id": uuid, "posicion": int, "nivel_pct": int}]
create or replace function public.fn_registrar_oxigeno(p_vehiculo_id uuid, p_lecturas jsonb)
returns json
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  c_umbral constant integer := 25;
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

