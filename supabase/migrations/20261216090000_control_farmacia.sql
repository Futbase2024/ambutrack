-- Control de caducidades de farmacia (revisión mensual del almacén sanitario)
--
-- Sustituye la hoja en papel "Control caducidad farmacia": por cada medicamento se cuentan
-- las unidades y se anotan sus caducidades (mes/año). La revisión es un RECUENTO: el stock
-- del almacén queda igual a lo contado. Con varias caducidades, todo el total va a la más
-- cercana (decisión del usuario, 16/12/2026) y el resto se anota en las observaciones.
--
--   farmacia_control_productos  → qué productos forman la hoja, su sección y su orden
--   farmacia_revisiones         → cabecera de cada revisión (quién, cuándo, origen)
--   farmacia_revision_lineas    → lo contado en cada producto
--
-- Escrituras solo por fn_registrar_revision_farmacia; lectura para admin y farmacia.

-- ---------------------------------------------------------------- Tablas
create table if not exists public.farmacia_control_productos (
  id           uuid primary key default gen_random_uuid(),
  empresa_id   uuid not null,
  producto_id  uuid not null references public.productos(id) on delete cascade,
  seccion      text not null check (btrim(seccion) <> ''),
  orden        integer not null default 0,
  nombre_hoja  text,
  activo       boolean not null default true,
  updated_at   timestamptz not null default now(),
  unique (empresa_id, producto_id)
);

create table if not exists public.farmacia_revisiones (
  id                  uuid primary key default gen_random_uuid(),
  empresa_id          uuid not null,
  almacen_id          uuid not null references public.almacenes(id),
  fecha               date not null default ((now() at time zone 'Europe/Madrid')::date),
  revisado_por        uuid not null default auth.uid(),
  revisado_por_nombre text not null,
  origen              text not null check (origen in ('importacion', 'manual')),
  documento_nombre    text,
  observaciones       text,
  n_lineas            integer not null default 0,
  n_ajustes           integer not null default 0,
  n_faltas            integer not null default 0,
  created_at          timestamptz not null default now()
);

create table if not exists public.farmacia_revision_lineas (
  id                uuid primary key default gen_random_uuid(),
  empresa_id        uuid not null,
  revision_id       uuid not null references public.farmacia_revisiones(id) on delete cascade,
  producto_id       uuid not null references public.productos(id),
  seccion           text not null,
  orden             integer not null default 0,
  nombre_hoja       text,
  caducidades       date[] not null default '{}',
  cantidad_anterior integer not null default 0,
  cantidad_contada  integer not null check (cantidad_contada between 0 and 99999),
  ajustada          boolean not null default false
);

create index if not exists farmacia_control_productos_empresa_idx on public.farmacia_control_productos (empresa_id);
create index if not exists farmacia_control_productos_producto_idx on public.farmacia_control_productos (producto_id);
create index if not exists farmacia_revisiones_empresa_idx on public.farmacia_revisiones (empresa_id, created_at desc);
create index if not exists farmacia_revisiones_almacen_idx on public.farmacia_revisiones (almacen_id);
create index if not exists farmacia_revision_lineas_revision_idx on public.farmacia_revision_lineas (revision_id);
create index if not exists farmacia_revision_lineas_empresa_idx on public.farmacia_revision_lineas (empresa_id);
create index if not exists farmacia_revision_lineas_producto_idx on public.farmacia_revision_lineas (producto_id);

-- ---------------------------------------------------------------- Multiempresa + RLS
drop trigger if exists trg_00_empresa on public.farmacia_control_productos;
create trigger trg_00_empresa before insert on public.farmacia_control_productos
  for each row execute function fn_set_empresa_id();
drop trigger if exists trg_00_empresa on public.farmacia_revisiones;
create trigger trg_00_empresa before insert on public.farmacia_revisiones
  for each row execute function fn_set_empresa_id('almacenes', 'almacen_id');
drop trigger if exists trg_00_empresa on public.farmacia_revision_lineas;
create trigger trg_00_empresa before insert on public.farmacia_revision_lineas
  for each row execute function fn_set_empresa_id('farmacia_revisiones', 'revision_id');

do $$
declare
  t text;
begin
  foreach t in array array['farmacia_control_productos', 'farmacia_revisiones', 'farmacia_revision_lineas'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('drop policy if exists p_empresa on public.%I', t);
    execute format(
      'create policy p_empresa on public.%I as restrictive for all '
      || 'using (empresa_id = (select fn_mi_empresa_id())) with check (empresa_id = (select fn_mi_empresa_id()))', t);
    execute format('drop policy if exists %I on public.%I', t || '_select', t);
    execute format(
      'create policy %I on public.%I for select to authenticated '
      || 'using ((select fn_rol_en(array[''admin'', ''responsable_farmacia''])))', t || '_select', t);
    execute format('revoke insert, update, delete on public.%I from anon, authenticated', t);
  end loop;
end;
$$;

-- ---------------------------------------------------------------- Almacén por defecto
create or replace function public.fn_farmacia_almacen(p_almacen_id uuid)
returns uuid
language plpgsql
stable
security definer
set search_path to 'public'
as $function$
declare
  v_almacen uuid;
begin
  v_almacen := coalesce(p_almacen_id,
                        (select id from almacenes
                          where empresa_id = fn_mi_empresa_id() and activo and id_vehiculo is null
                          order by nombre, id limit 1));
  if v_almacen is null then
    raise exception 'La empresa no tiene almacén' using errcode = 'P0002';
  end if;
  perform fn_exigir_misma_empresa('almacenes', v_almacen);
  return v_almacen;
end;
$function$;

-- ---------------------------------------------------------------- Caducidades vigentes de un producto
-- Fechas de los lotes con stock + las "otras caducidades" de la última revisión (que no tienen
-- lote propio por la opción "todo a la más cercana") posteriores a la primera fecha con stock.
create or replace function public.fn_farmacia_caducidades(p_almacen_id uuid, p_producto_id uuid)
returns date[]
language sql
stable
security definer
set search_path to 'public'
as $function$
  with stock_fechas as (
    select fecha_caducidad as d
      from stock
     where id_almacen = p_almacen_id and id_producto = p_producto_id and numero_serie is null
       and activo and cantidad_actual > 0 and fecha_caducidad is not null
  ), ultima as (
    select l.caducidades
      from farmacia_revision_lineas l
      join farmacia_revisiones r on r.id = l.revision_id
     where r.almacen_id = p_almacen_id and l.producto_id = p_producto_id
     order by r.created_at desc
     limit 1
  )
  select coalesce(array_agg(distinct d order by d), '{}')
    from (
      select d from stock_fechas
      union
      select x from ultima, unnest(ultima.caducidades) x
       where x > (select min(d) from stock_fechas)
    ) f;
$function$;

revoke all on function public.fn_farmacia_caducidades(uuid, uuid) from public, anon, authenticated;

-- ---------------------------------------------------------------- Estado actual de la hoja
-- Una fila por producto de la hoja de control (aunque no tenga stock) con lo que hay en el almacén
create or replace function public.fn_farmacia_estado_control(p_almacen_id uuid default null)
returns table (
  producto_id uuid,
  nombre      text,
  seccion     text,
  orden       integer,
  nombre_hoja text,
  cantidad    integer,
  caducidades date[]
)
language plpgsql
stable
security definer
set search_path to 'public'
as $function$
declare
  v_almacen uuid;
begin
  if coalesce(fn_rol_en(array['admin', 'responsable_farmacia']), false) = false then
    raise exception 'Permiso denegado: solo farmacia o administración' using errcode = '42501';
  end if;
  v_almacen := fn_farmacia_almacen(p_almacen_id);

  return query
  select c.producto_id, p.nombre::text, c.seccion, c.orden, c.nombre_hoja,
         coalesce(sum(s.cantidad_actual), 0)::integer,
         fn_farmacia_caducidades(v_almacen, c.producto_id)
    from farmacia_control_productos c
    join productos p on p.id = c.producto_id
    left join stock s on s.id_producto = c.producto_id and s.id_almacen = v_almacen
                     and s.activo and s.numero_serie is null
   where c.empresa_id = fn_mi_empresa_id() and c.activo
   group by c.producto_id, p.nombre, c.seccion, c.orden, c.nombre_hoja
   order by c.orden, p.nombre;
end;
$function$;

-- ---------------------------------------------------------------- Registrar revisión (recuento)
-- p_lineas: [{producto_id, seccion, orden, nombre_hoja, cantidad, caducidades: ['YYYY-MM-DD', ...]}]
-- Devuelve {revision_id, lineas, ajustes, faltas}
create or replace function public.fn_registrar_revision_farmacia(
  p_lineas        jsonb,
  p_origen        text,
  p_almacen_id    uuid default null,
  p_documento     text default null,
  p_observaciones text default null
)
returns json
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_almacen   uuid;
  v_empresa   uuid := fn_mi_empresa_id();
  v_revision  uuid;
  v_nombre    text;
  v_linea     jsonb;
  v_prod      uuid;
  v_cantidad  integer;
  v_cads      date[];
  v_cad       date;
  v_ant       integer;
  v_cads_ant  date[];
  v_ajustar   boolean;
  v_stock     uuid;
  v_seccion   text;
  v_orden     integer;
  v_hoja      text;
  v_obs       text;
  v_ref       text;
  v_lineas    integer := 0;
  v_ajustes   integer := 0;
  v_faltas    integer := 0;
begin
  if coalesce(fn_rol_en(array['admin', 'responsable_farmacia']), false) = false then
    raise exception 'Permiso denegado: solo farmacia o administración' using errcode = '42501';
  end if;
  if p_origen not in ('importacion', 'manual') then
    raise exception 'Origen no válido: %', p_origen using errcode = '22023';
  end if;
  if p_lineas is null or jsonb_typeof(p_lineas) <> 'array' or jsonb_array_length(p_lineas) = 0 then
    raise exception 'La revisión no tiene líneas' using errcode = '22023';
  end if;
  if jsonb_array_length(p_lineas) > 600 then
    raise exception 'Demasiadas líneas (máx. 600)' using errcode = '22023';
  end if;
  if (select count(distinct l ->> 'producto_id') from jsonb_array_elements(p_lineas) l)
     <> jsonb_array_length(p_lineas) then
    raise exception 'Hay productos repetidos en la revisión' using errcode = '22023';
  end if;
  v_almacen := fn_farmacia_almacen(p_almacen_id);

  select upper(coalesce(nullif(btrim(concat_ws(' ', tp.nombre, tp.apellidos)), ''),
                        nullif(btrim(concat_ws(' ', u.nombre, u.apellidos)), ''),
                        u.email, 'DESCONOCIDO'))
    into v_nombre
    from usuarios u
    left join tpersonal tp on tp.usuario_id = u.id
   where u.id = auth.uid()
   limit 1;

  insert into farmacia_revisiones (empresa_id, almacen_id, revisado_por, revisado_por_nombre, origen,
                                   documento_nombre, observaciones)
  values (v_empresa, v_almacen, auth.uid(), coalesce(v_nombre, 'DESCONOCIDO'), p_origen,
          nullif(btrim(p_documento), ''), nullif(btrim(p_observaciones), ''))
  returning id into v_revision;
  v_ref := 'REV-FAR ' || to_char((now() at time zone 'Europe/Madrid'), 'DD/MM/YYYY');

  for v_linea in select * from jsonb_array_elements(p_lineas) loop
    v_prod := nullif(v_linea ->> 'producto_id', '')::uuid;
    if not exists (select 1 from productos where id = v_prod) then
      raise exception 'Producto no válido: %', v_linea ->> 'producto_id' using errcode = '22023';
    end if;
    v_cantidad := (v_linea ->> 'cantidad')::integer;
    if v_cantidad is null or v_cantidad < 0 or v_cantidad > 99999 then
      raise exception 'Cantidad no válida en %', coalesce(v_linea ->> 'nombre_hoja', v_prod::text)
        using errcode = '22023';
    end if;
    select coalesce(array_agg(distinct d::date order by d::date), '{}')
      into v_cads
      from jsonb_array_elements_text(coalesce(v_linea -> 'caducidades', '[]'::jsonb)) d;
    v_cad := v_cads[1];
    v_seccion := upper(coalesce(nullif(btrim(v_linea ->> 'seccion'), ''), 'OTROS'));
    v_orden := coalesce((v_linea ->> 'orden')::integer, 0);
    v_hoja := nullif(btrim(v_linea ->> 'nombre_hoja'), '');

    -- Lo que hay ahora (sin números de serie: eso es electromedicina)
    perform 1 from stock
      where id_almacen = v_almacen and id_producto = v_prod and numero_serie is null
      for update;
    select coalesce(sum(cantidad_actual), 0)::integer, fn_farmacia_caducidades(v_almacen, v_prod)
      into v_ant, v_cads_ant
      from stock
     where id_almacen = v_almacen and id_producto = v_prod and numero_serie is null and activo;

    v_ajustar := v_ant <> v_cantidad or (v_cantidad > 0 and v_cads_ant <> v_cads);

    if v_ajustar then
      -- Recuento: los lotes con número de lote se vacían y todo queda en la fila sin lote
      update stock
         set cantidad_actual = 0, updated_by = auth.uid()
       where id_almacen = v_almacen and id_producto = v_prod and numero_serie is null
         and lote is not null and cantidad_actual <> 0;

      v_obs := case when cardinality(v_cads) > 1 then
                 'Revisión de farmacia: otras caducidades '
                 || (select string_agg(to_char(d, 'MM/YY'), ', ') from unnest(v_cads[2:]) d)
               end;

      select id into v_stock from stock
       where id_almacen = v_almacen and id_producto = v_prod and lote is null and numero_serie is null;
      if v_stock is null then
        if v_cantidad > 0 then
          insert into stock (id_almacen, id_producto, cantidad_actual, fecha_caducidad, fecha_entrada,
                             observaciones, activo, updated_by)
          values (v_almacen, v_prod, v_cantidad, v_cad, current_date, v_obs, true, auth.uid());
        end if;
      else
        update stock
           set cantidad_actual = v_cantidad,
               fecha_caducidad = v_cad,
               observaciones = v_obs,
               activo = true,
               updated_by = auth.uid()
         where id = v_stock;
      end if;
      v_stock := null;

      insert into movimientos_stock (producto_id, tipo, cantidad, cantidad_anterior, cantidad_nueva, motivo,
                                     referencia, id_almacen_destino, usuario_id, observaciones)
      values (v_prod, 'ajuste', abs(v_cantidad - v_ant), v_ant, v_cantidad, 'Revisión de farmacia (recuento)',
              v_ref, v_almacen, auth.uid(), v_hoja);
      v_ajustes := v_ajustes + 1;
    end if;

    insert into farmacia_control_productos (empresa_id, producto_id, seccion, orden, nombre_hoja, activo)
    values (v_empresa, v_prod, v_seccion, v_orden, v_hoja, true)
    on conflict (empresa_id, producto_id) do update
      set seccion = excluded.seccion,
          orden = excluded.orden,
          nombre_hoja = coalesce(excluded.nombre_hoja, farmacia_control_productos.nombre_hoja),
          activo = true,
          updated_at = now();

    insert into farmacia_revision_lineas (empresa_id, revision_id, producto_id, seccion, orden, nombre_hoja,
                                          caducidades, cantidad_anterior, cantidad_contada, ajustada)
    values (v_empresa, v_revision, v_prod, v_seccion, v_orden, v_hoja, v_cads, v_ant, v_cantidad, v_ajustar);

    v_lineas := v_lineas + 1;
    if v_cantidad = 0 then
      v_faltas := v_faltas + 1;
    end if;
  end loop;

  update farmacia_revisiones
     set n_lineas = v_lineas, n_ajustes = v_ajustes, n_faltas = v_faltas
   where id = v_revision;

  return json_build_object('revision_id', v_revision, 'lineas', v_lineas, 'ajustes', v_ajustes,
                           'faltas', v_faltas);
end;
$function$;

-- Quitar un producto de la hoja (no toca el stock)
create or replace function public.fn_farmacia_quitar_de_control(p_producto_id uuid)
returns void
language plpgsql
security definer
set search_path to 'public'
as $function$
begin
  if coalesce(fn_rol_en(array['admin', 'responsable_farmacia']), false) = false then
    raise exception 'Permiso denegado: solo farmacia o administración' using errcode = '42501';
  end if;
  update farmacia_control_productos
     set activo = false, updated_at = now()
   where empresa_id = fn_mi_empresa_id() and producto_id = p_producto_id;
end;
$function$;

revoke all on function public.fn_farmacia_almacen(uuid) from public, anon, authenticated;
revoke all on function public.fn_farmacia_estado_control(uuid) from public, anon;
revoke all on function public.fn_registrar_revision_farmacia(jsonb, text, uuid, text, text) from public, anon;
revoke all on function public.fn_farmacia_quitar_de_control(uuid) from public, anon;
grant execute on function public.fn_farmacia_estado_control(uuid) to authenticated;
grant execute on function public.fn_registrar_revision_farmacia(jsonb, text, uuid, text, text) to authenticated;
grant execute on function public.fn_farmacia_quitar_de_control(uuid) to authenticated;
