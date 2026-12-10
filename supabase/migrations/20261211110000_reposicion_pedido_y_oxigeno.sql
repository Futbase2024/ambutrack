-- Pedido de material (varias líneas) y control de nivel de oxígeno
-- Plan: docs/plans/reposicion_pedido_y_oxigeno.md

-- ---------------------------------------------------------------- Solicitudes: pedido, causa y nota
alter table public.solicitudes_reposicion
  add column if not exists pedido_id uuid,
  add column if not exists nota_resolucion text;

create index if not exists solicitudes_reposicion_pedido_idx
  on public.solicitudes_reposicion (pedido_id) where pedido_id is not null;

alter table public.solicitudes_reposicion drop constraint if exists solicitudes_reposicion_causa_check;
alter table public.solicitudes_reposicion add constraint solicitudes_reposicion_causa_check
  check (causa = any (array['caducidad', 'falta', 'deterioro', 'oxigeno_bajo', 'otro']));

-- ---------------------------------------------------------------- Pedido de varias líneas
-- p_lineas: [{"producto_id": uuid, "cantidad": int, "causa": text}]
-- Las líneas con una solicitud pendiente del mismo producto en el vehículo se omiten (no falla el pedido).
create or replace function public.fn_solicitar_reposicion_pedido(
  p_vehiculo_id uuid,
  p_lineas jsonb,
  p_observaciones text default null
) returns json
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_pedido   uuid := gen_random_uuid();
  v_linea    jsonb;
  v_producto uuid;
  v_cantidad integer;
  v_causa    text;
  v_sv       uuid;
  v_id       uuid;
  v_nombre   text;
  v_creadas  jsonb := '[]'::jsonb;
  v_omitidas jsonb := '[]'::jsonb;
  v_resumen  text := '';
  v_matricula text;
begin
  perform fn_exigir_misma_empresa('tvehiculos', p_vehiculo_id);
  if auth.uid() is null or fn_rol_actual() is null then
    raise exception 'Permiso denegado' using errcode = '42501';
  end if;
  if p_lineas is null or jsonb_typeof(p_lineas) <> 'array' or jsonb_array_length(p_lineas) = 0 then
    raise exception 'El pedido no tiene líneas' using errcode = '22023';
  end if;
  if jsonb_array_length(p_lineas) > 100 then
    raise exception 'Demasiadas líneas en el pedido (máx. 100)' using errcode = '22023';
  end if;
  select matricula into v_matricula from tvehiculos where id = p_vehiculo_id;
  if v_matricula is null then
    raise exception 'Vehículo no encontrado' using errcode = 'P0002';
  end if;

  for v_linea in select * from jsonb_array_elements(p_lineas) loop
    v_producto := nullif(v_linea ->> 'producto_id', '')::uuid;
    v_cantidad := (v_linea ->> 'cantidad')::integer;
    v_causa := coalesce(nullif(v_linea ->> 'causa', ''), 'falta');

    select upper(nombre) into v_nombre from productos where id = v_producto and activo;
    if v_nombre is null then
      raise exception 'Producto no válido: %', v_producto using errcode = '22023';
    end if;
    if v_cantidad is null or v_cantidad <= 0 or v_cantidad > 999 then
      raise exception 'Cantidad no válida para %: %', v_nombre, v_cantidad using errcode = '22023';
    end if;
    if v_causa not in ('caducidad', 'falta', 'deterioro', 'oxigeno_bajo', 'otro') then
      raise exception 'Causa no válida: %', v_causa using errcode = '22023';
    end if;

    if exists (select 1 from solicitudes_reposicion
                where vehiculo_id = p_vehiculo_id and producto_id = v_producto and estado = 'pendiente') then
      v_omitidas := v_omitidas || jsonb_build_object('producto_id', v_producto, 'producto', v_nombre,
                                                     'motivo', 'Ya hay una solicitud pendiente');
      continue;
    end if;

    select id into v_sv from stock_vehiculo
     where vehiculo_id = p_vehiculo_id and producto_id = v_producto
     order by excluido, (plantilla_item_id is null), id
     limit 1;

    insert into solicitudes_reposicion (vehiculo_id, producto_id, stock_vehiculo_id, cantidad, causa, observaciones,
                                        pedido_id)
    values (p_vehiculo_id, v_producto, v_sv, v_cantidad, v_causa, nullif(btrim(p_observaciones), ''), v_pedido)
    returning id into v_id;

    v_creadas := v_creadas || jsonb_build_object('id', v_id, 'producto_id', v_producto, 'producto', v_nombre,
                                                 'cantidad', v_cantidad);
    v_resumen := v_resumen || case when v_resumen = '' then '' else ', ' end || v_nombre || ' ×' || v_cantidad;
  end loop;

  if jsonb_array_length(v_creadas) > 0 then
    perform crear_notificacion_farmacia(
      'reposicion_solicitada',
      'Pedido de material · ' || v_matricula,
      left(jsonb_array_length(v_creadas) || ' producto(s): ' || v_resumen, 400),
      'solicitud_reposicion',
      (v_creadas -> 0 ->> 'id'),
      jsonb_build_object('vehiculo_id', p_vehiculo_id, 'pedido_id', v_pedido, 'lineas', jsonb_array_length(v_creadas)),
      auth.uid()
    );
  end if;

  return json_build_object(
    'pedido_id', case when jsonb_array_length(v_creadas) > 0 then v_pedido end,
    'creadas', v_creadas,
    'omitidas', v_omitidas
  );
end;
$$;

-- ---------------------------------------------------------------- Atender sin almacén
-- Marca como servida sin movimiento de stock (p. ej. cambio de botella por el proveedor de gases)
create or replace function public.fn_atender_reposicion_sin_almacen(p_id uuid, p_nota text)
returns void
language plpgsql
security definer
set search_path to 'public'
as $$
begin
  perform fn_sv_exigir_almacen();
  perform fn_exigir_misma_empresa('solicitudes_reposicion', p_id);
  if nullif(btrim(p_nota), '') is null then
    raise exception 'Indica cómo se ha atendido la solicitud' using errcode = '22023';
  end if;
  update solicitudes_reposicion
     set estado = 'servida', nota_resolucion = btrim(p_nota), resuelto_por = auth.uid(), resuelta_at = now(),
         updated_at = now()
   where id = p_id and estado = 'pendiente';
  if not found then
    raise exception 'La solicitud no existe o ya está resuelta' using errcode = '22023';
  end if;
  perform fn_sr_avisar_solicitante(p_id, 'Reposición atendida', fn_sr_descripcion(p_id) || ' · ' || btrim(p_nota));
end;
$$;

-- ---------------------------------------------------------------- Lecturas de oxígeno
create table if not exists public.lecturas_oxigeno (
  id                uuid primary key default gen_random_uuid(),
  empresa_id        uuid not null,
  vehiculo_id       uuid not null references public.tvehiculos(id) on delete cascade,
  stock_vehiculo_id uuid not null references public.stock_vehiculo(id) on delete cascade,
  producto_id       uuid not null references public.productos(id),
  posicion          smallint not null check (posicion between 1 and 20),
  nivel_pct         smallint not null check (nivel_pct between 0 and 100),
  registrado_por    uuid not null default auth.uid(),
  created_at        timestamptz not null default now()
);

create index if not exists lecturas_oxigeno_botella_idx
  on public.lecturas_oxigeno (stock_vehiculo_id, posicion, created_at desc);
create index if not exists lecturas_oxigeno_vehiculo_idx
  on public.lecturas_oxigeno (vehiculo_id, created_at desc);
create index if not exists lecturas_oxigeno_empresa_idx on public.lecturas_oxigeno (empresa_id);
create index if not exists lecturas_oxigeno_producto_idx on public.lecturas_oxigeno (producto_id);

drop trigger if exists trg_00_empresa on public.lecturas_oxigeno;
create trigger trg_00_empresa before insert on public.lecturas_oxigeno
  for each row execute function fn_set_empresa_id('tvehiculos', 'vehiculo_id');

alter table public.lecturas_oxigeno enable row level security;

-- Solo lectura por la API: las escrituras van por fn_registrar_oxigeno
drop policy if exists p_empresa on public.lecturas_oxigeno;
create policy p_empresa on public.lecturas_oxigeno as restrictive for all
  using (empresa_id = (select fn_mi_empresa_id()))
  with check (empresa_id = (select fn_mi_empresa_id()));
drop policy if exists lecturas_oxigeno_select on public.lecturas_oxigeno;
create policy lecturas_oxigeno_select on public.lecturas_oxigeno for select to authenticated using (true);

revoke insert, update, delete on public.lecturas_oxigeno from anon, authenticated;

-- Botellas de un vehículo: una fila por unidad (línea de dotación × posición) con su última lectura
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
         nullif(upper(btrim(coalesce(u.nombre, '') || ' ' || coalesce(u.apellidos, ''))), '')::text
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
    left join usuarios u on u.id = l.registrado_por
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

revoke all on function public.fn_solicitar_reposicion_pedido(uuid, jsonb, text) from public, anon;
revoke all on function public.fn_atender_reposicion_sin_almacen(uuid, text) from public, anon;
revoke all on function public.fn_estado_oxigeno(uuid) from public, anon;
revoke all on function public.fn_registrar_oxigeno(uuid, jsonb) from public, anon;
grant execute on function public.fn_solicitar_reposicion_pedido(uuid, jsonb, text) to authenticated;
grant execute on function public.fn_atender_reposicion_sin_almacen(uuid, text) to authenticated;
grant execute on function public.fn_estado_oxigeno(uuid) to authenticated;
grant execute on function public.fn_registrar_oxigeno(uuid, jsonb) to authenticated;
