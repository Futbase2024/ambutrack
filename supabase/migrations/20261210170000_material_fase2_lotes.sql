-- =====================================================================================
-- Material y caducidades · Fase 2 · T1 + T3: lotes por línea de dotación, FEFO,
-- reponer caducado y devolver al almacén.
-- Plan: docs/plans/material_caducidades_fase2.md (D1-A, D3-A, D4-A)
-- =====================================================================================

-- -------------------------------------------------------------------------------------
-- 1. Tabla de lotes por línea de stock_vehiculo
-- -------------------------------------------------------------------------------------
create table if not exists public.stock_vehiculo_lotes (
  id                uuid primary key default gen_random_uuid(),
  empresa_id        uuid not null,
  stock_vehiculo_id uuid not null references public.stock_vehiculo(id) on delete cascade,
  lote              varchar check (lote is null or btrim(lote) <> ''),
  fecha_caducidad   date,
  cantidad          integer not null default 0 check (cantidad >= 0),
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now(),
  updated_by        uuid
);

create unique index if not exists stock_vehiculo_lotes_linea_lote_uk
  on public.stock_vehiculo_lotes (stock_vehiculo_id, lote, fecha_caducidad) nulls not distinct;
create index if not exists stock_vehiculo_lotes_empresa_fecha_idx
  on public.stock_vehiculo_lotes (empresa_id, fecha_caducidad);

create trigger trg_00_empresa before insert on public.stock_vehiculo_lotes
  for each row execute function public.fn_set_empresa_id('stock_vehiculo', 'stock_vehiculo_id');

alter table public.stock_vehiculo_lotes enable row level security;

create policy p_empresa on public.stock_vehiculo_lotes as restrictive for all
  using (empresa_id = (select public.fn_mi_empresa_id()))
  with check (empresa_id = (select public.fn_mi_empresa_id()));

-- Lectura abierta dentro de la empresa (igual que stock_vehiculo). Las escrituras solo por funciones.
create policy stock_vehiculo_lotes_select on public.stock_vehiculo_lotes
  for select to authenticated using (true);

-- -------------------------------------------------------------------------------------
-- 2. Sincronización lotes ⇄ fila padre
--    Bandera de transacción ambutrack.sv_sync = '1' para no entrar en bucle.
-- -------------------------------------------------------------------------------------

-- Recalcula cantidad, caducidad más próxima y lote de la fila padre a partir de sus lotes
create or replace function public.fn_sv_recalcular(p_sv uuid)
returns void
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_prev  text := coalesce(current_setting('ambutrack.sv_sync', true), '');
  v_cant  integer;
  v_fecha date;
  v_lote  varchar;
begin
  select coalesce(sum(cantidad), 0)::integer into v_cant
    from stock_vehiculo_lotes where stock_vehiculo_id = p_sv;

  select fecha_caducidad, lote into v_fecha, v_lote
    from stock_vehiculo_lotes
   where stock_vehiculo_id = p_sv
   order by (cantidad > 0) desc, fecha_caducidad nulls last, lote nulls last
   limit 1;

  perform set_config('ambutrack.sv_sync', '1', true);
  update stock_vehiculo
     set cantidad_actual = v_cant, fecha_caducidad = v_fecha, lote = v_lote
   where id = p_sv
     and (cantidad_actual, fecha_caducidad, lote) is distinct from (v_cant, v_fecha, v_lote);
  perform set_config('ambutrack.sv_sync', v_prev, true);
end;
$$;

-- Lotes cambian → recalcular padre
create or replace function public.fn_svl_tras_cambio()
returns trigger
language plpgsql
security definer
set search_path to 'public'
as $$
begin
  if coalesce(current_setting('ambutrack.sv_sync', true), '') = '1' then
    return null;
  end if;
  if tg_op in ('UPDATE', 'DELETE') then
    perform fn_sv_recalcular(old.stock_vehiculo_id);
  end if;
  if tg_op = 'INSERT' or (tg_op = 'UPDATE' and new.stock_vehiculo_id <> old.stock_vehiculo_id) then
    perform fn_sv_recalcular(new.stock_vehiculo_id);
  end if;
  return null;
end;
$$;

create trigger trg_svl_tras_cambio after insert or update or delete on public.stock_vehiculo_lotes
  for each row execute function public.fn_svl_tras_cambio();

-- Alta de una línea con cantidad, lote o caducidad → su primer lote
create or replace function public.fn_sv_lote_inicial()
returns trigger
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_prev text := coalesce(current_setting('ambutrack.sv_sync', true), '');
begin
  if v_prev = '1' then
    return null;
  end if;
  if new.cantidad_actual > 0 or new.lote is not null or new.fecha_caducidad is not null then
    perform set_config('ambutrack.sv_sync', '1', true);
    insert into stock_vehiculo_lotes (empresa_id, stock_vehiculo_id, lote, fecha_caducidad, cantidad, updated_by)
    values (new.empresa_id, new.id, nullif(btrim(new.lote), ''), new.fecha_caducidad, new.cantidad_actual, auth.uid());
    perform set_config('ambutrack.sv_sync', v_prev, true);
  end if;
  return null;
end;
$$;

create trigger trg_sv_lote_inicial after insert on public.stock_vehiculo
  for each row execute function public.fn_sv_lote_inicial();

-- Escrituras directas a la fila padre (web/móvil antiguos, registrar_movimiento_stock, silla eléctrica):
--   · con 0-1 lotes con unidades: el lote refleja la fila;
--   · con varios lotes: no se puede cambiar lote/caducidad desde la fila; la cantidad que sube va a un lote
--     sin identificar y la que baja se consume por orden de caducidad (FEFO).
create or replace function public.fn_sv_espejo_lotes()
returns trigger
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_prev  text := coalesce(current_setting('ambutrack.sv_sync', true), '');
  v_n     integer;
  v_resto integer;
  v_resta integer;
  r       record;
begin
  if v_prev = '1'
     or (new.cantidad_actual, new.lote, new.fecha_caducidad)
        is not distinct from (old.cantidad_actual, old.lote, old.fecha_caducidad) then
    return new;
  end if;

  select count(*) into v_n from stock_vehiculo_lotes where stock_vehiculo_id = new.id and cantidad > 0;
  perform set_config('ambutrack.sv_sync', '1', true);

  if v_n <= 1 then
    delete from stock_vehiculo_lotes where stock_vehiculo_id = new.id;
    if new.cantidad_actual > 0 or new.lote is not null or new.fecha_caducidad is not null then
      insert into stock_vehiculo_lotes (empresa_id, stock_vehiculo_id, lote, fecha_caducidad, cantidad, updated_by)
      values (new.empresa_id, new.id, nullif(btrim(new.lote), ''), new.fecha_caducidad, new.cantidad_actual,
              auth.uid());
    end if;
  else
    if new.lote is distinct from old.lote or new.fecha_caducidad is distinct from old.fecha_caducidad then
      perform set_config('ambutrack.sv_sync', v_prev, true);
      raise exception 'Esta línea tiene varios lotes: modifica el lote concreto' using errcode = '22023';
    end if;
    if new.cantidad_actual > old.cantidad_actual then
      insert into stock_vehiculo_lotes (empresa_id, stock_vehiculo_id, lote, fecha_caducidad, cantidad, updated_by)
      values (new.empresa_id, new.id, null, null, new.cantidad_actual - old.cantidad_actual, auth.uid())
      on conflict (stock_vehiculo_id, lote, fecha_caducidad)
      do update set cantidad = stock_vehiculo_lotes.cantidad + excluded.cantidad, updated_at = now(),
                    updated_by = excluded.updated_by;
    else
      v_resto := old.cantidad_actual - new.cantidad_actual;
      for r in
        select id, cantidad from stock_vehiculo_lotes
         where stock_vehiculo_id = new.id and cantidad > 0
         order by fecha_caducidad nulls last, created_at
      loop
        exit when v_resto <= 0;
        v_resta := least(r.cantidad, v_resto);
        update stock_vehiculo_lotes set cantidad = cantidad - v_resta, updated_at = now(), updated_by = auth.uid()
         where id = r.id;
        v_resto := v_resto - v_resta;
      end loop;
      delete from stock_vehiculo_lotes where stock_vehiculo_id = new.id and cantidad = 0;
    end if;
    select fecha_caducidad, lote into new.fecha_caducidad, new.lote
      from stock_vehiculo_lotes
     where stock_vehiculo_id = new.id
     order by (cantidad > 0) desc, fecha_caducidad nulls last, lote nulls last
     limit 1;
  end if;

  perform set_config('ambutrack.sv_sync', v_prev, true);
  return new;
end;
$$;

-- Nombre posterior a trg_stock_vehiculo_proteger_plantilla: se ejecuta después (orden alfabético)
create trigger trg_sv_lotes_espejo before update on public.stock_vehiculo
  for each row execute function public.fn_sv_espejo_lotes();

-- -------------------------------------------------------------------------------------
-- 3. Datos: un lote por cada fila con cantidad, lote o caducidad; fusión de filas manuales
-- -------------------------------------------------------------------------------------
select set_config('ambutrack.sv_sync', '1', true);

insert into public.stock_vehiculo_lotes (empresa_id, stock_vehiculo_id, lote, fecha_caducidad, cantidad, updated_by,
                                         created_at, updated_at)
select sv.empresa_id, sv.id, nullif(btrim(sv.lote), ''), sv.fecha_caducidad, sv.cantidad_actual, sv.updated_by,
       coalesce(sv.updated_at, now()), coalesce(sv.updated_at, now())
  from public.stock_vehiculo sv
 where sv.cantidad_actual > 0 or sv.lote is not null or sv.fecha_caducidad is not null
on conflict do nothing;

-- Filas manuales del mismo vehículo y producto → lotes de una sola línea
-- (destino: línea de plantilla si existe; si no, la manual más antigua)
create temporary table tmp_sv_fusion on commit drop as
with grupos as (
  select vehiculo_id, producto_id
    from public.stock_vehiculo
   group by vehiculo_id, producto_id
  having count(*) > 1 and bool_or(plantilla_item_id is null)
),
destinos as (
  select distinct on (sv.vehiculo_id, sv.producto_id) sv.vehiculo_id, sv.producto_id, sv.id as destino_id
    from public.stock_vehiculo sv
    join grupos g using (vehiculo_id, producto_id)
   order by sv.vehiculo_id, sv.producto_id, sv.excluido, (sv.plantilla_item_id is null), sv.updated_at, sv.id
)
select sv.id as origen_id, d.destino_id
  from public.stock_vehiculo sv
  join destinos d using (vehiculo_id, producto_id)
 where sv.id <> d.destino_id and sv.plantilla_item_id is null;

insert into public.stock_vehiculo_lotes (empresa_id, stock_vehiculo_id, lote, fecha_caducidad, cantidad, updated_by)
select l.empresa_id, f.destino_id, l.lote, l.fecha_caducidad, l.cantidad, l.updated_by
  from public.stock_vehiculo_lotes l
  join tmp_sv_fusion f on f.origen_id = l.stock_vehiculo_id
on conflict (stock_vehiculo_id, lote, fecha_caducidad)
do update set cantidad = stock_vehiculo_lotes.cantidad + excluded.cantidad;

update public.movimientos_stock m
   set stock_vehiculo_id = f.destino_id
  from tmp_sv_fusion f
 where m.stock_vehiculo_id = f.origen_id;

delete from public.stock_vehiculo sv using tmp_sv_fusion f where sv.id = f.origen_id;

select public.fn_sv_recalcular(destino_id) from (select distinct destino_id from tmp_sv_fusion) d;

select set_config('ambutrack.sv_sync', '', true);

-- El lote ya no identifica la fila: puede haber varios lotes por línea
alter table public.stock_vehiculo drop constraint if exists stock_vehiculo_vehiculo_id_producto_id_lote_key;
create index if not exists stock_vehiculo_vehiculo_producto_idx on public.stock_vehiculo (vehiculo_id, producto_id);

-- -------------------------------------------------------------------------------------
-- 4. Funciones de apoyo (internas, sin grant)
-- -------------------------------------------------------------------------------------
create or replace function public.fn_sv_exigir_almacen()
returns void
language plpgsql
stable
security definer
set search_path to 'public'
as $$
begin
  if coalesce(public.fn_rol_en(array['admin', 'jefe_mantenimiento', 'tecnico']), false) = false then
    raise exception 'Permiso denegado: solo personal de almacén' using errcode = '42501';
  end if;
end;
$$;

-- Línea del vehículo donde entra un producto: plantilla vigente > manual; si no hay, crea una manual
create or replace function public.fn_sv_linea_destino(p_vehiculo_id uuid, p_producto_id uuid)
returns uuid
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_id uuid;
begin
  select id into v_id
    from stock_vehiculo
   where vehiculo_id = p_vehiculo_id and producto_id = p_producto_id
   order by excluido, (plantilla_item_id is null), id
   limit 1
   for update;
  if v_id is null then
    insert into stock_vehiculo (vehiculo_id, producto_id, cantidad_actual, origen, updated_by)
    values (p_vehiculo_id, p_producto_id, 0, 'manual', auth.uid())
    returning id into v_id;
  end if;
  return v_id;
end;
$$;

-- Lote del almacén que antes caduca (FEFO), con unidades y sin caducar
create or replace function public.fn_lote_fefo(p_producto_id uuid, p_almacen_id uuid default null)
returns uuid
language sql
stable
security definer
set search_path to 'public'
as $$
  select s.id
    from stock s
   where s.id_producto = p_producto_id
     and s.activo
     and s.empresa_id = public.fn_mi_empresa_id()
     and (p_almacen_id is null or s.id_almacen = p_almacen_id)
     and s.cantidad_actual - coalesce(s.cantidad_reservada, 0) > 0
     and (s.fecha_caducidad is null or s.fecha_caducidad >= current_date)
   order by s.fecha_caducidad nulls last, s.created_at, s.id
   limit 1;
$$;

-- Resta unidades de un lote del vehículo; si queda a 0 se borra
create or replace function public.fn_svl_restar(p_lote_id uuid, p_cantidad integer)
returns void
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_restante integer;
begin
  update stock_vehiculo_lotes
     set cantidad = cantidad - p_cantidad, updated_at = now(), updated_by = auth.uid()
   where id = p_lote_id
  returning cantidad into v_restante;
  if v_restante = 0 then
    delete from stock_vehiculo_lotes where id = p_lote_id;
  end if;
end;
$$;

-- Transferencia almacén → vehículo (lote a lote)
create or replace function public.fn_sv_transferir_interno(
  p_stock_id uuid,
  p_vehiculo_id uuid,
  p_cantidad integer,
  p_motivo text,
  p_motivo_no_fefo text,
  p_exigir_fefo boolean
)
returns json
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_origen  stock%rowtype;
  v_fefo    uuid;
  v_sv      uuid;
  v_lote_id uuid;
  v_ant     integer;
  v_nueva   integer;
  v_mov     uuid;
  v_obs     text;
begin
  perform fn_exigir_misma_empresa('stock', p_stock_id);
  perform fn_exigir_misma_empresa('tvehiculos', p_vehiculo_id);
  perform fn_sv_exigir_almacen();

  if p_cantidad is null or p_cantidad <= 0 then
    raise exception 'Cantidad no válida: %', p_cantidad using errcode = '22023';
  end if;
  if not exists (select 1 from tvehiculos where id = p_vehiculo_id) then
    raise exception 'Vehículo no encontrado' using errcode = 'P0002';
  end if;

  select * into v_origen from stock where id = p_stock_id and activo for update;
  if not found then
    raise exception 'Lote del almacén no encontrado o inactivo' using errcode = 'P0002';
  end if;
  if v_origen.fecha_caducidad is not null and v_origen.fecha_caducidad < current_date then
    raise exception 'El lote % del almacén está caducado', coalesce(v_origen.lote, '(sin lote)') using errcode = '22023';
  end if;
  if v_origen.cantidad_actual < p_cantidad then
    raise exception 'Stock insuficiente. Disponible: %, solicitado: %', v_origen.cantidad_actual, p_cantidad
      using errcode = '22023';
  end if;

  v_fefo := fn_lote_fefo(v_origen.id_producto, v_origen.id_almacen);
  if v_fefo is distinct from p_stock_id then
    if p_exigir_fefo and nullif(btrim(p_motivo_no_fefo), '') is null then
      raise exception 'Hay un lote que caduca antes: indica el motivo para usar este'
        using errcode = '22023', hint = 'FEFO';
    end if;
    if nullif(btrim(p_motivo_no_fefo), '') is not null then
      v_obs := 'Fuera de FEFO: ' || btrim(p_motivo_no_fefo);
    end if;
  end if;

  v_sv := fn_sv_linea_destino(p_vehiculo_id, v_origen.id_producto);
  select cantidad_actual into v_ant from stock_vehiculo where id = v_sv;

  insert into stock_vehiculo_lotes (stock_vehiculo_id, lote, fecha_caducidad, cantidad, updated_by)
  values (v_sv, nullif(btrim(v_origen.lote), ''), v_origen.fecha_caducidad, p_cantidad, auth.uid())
  on conflict (stock_vehiculo_id, lote, fecha_caducidad)
  do update set cantidad = stock_vehiculo_lotes.cantidad + excluded.cantidad, updated_at = now(),
                updated_by = excluded.updated_by
  returning id into v_lote_id;

  update stock
     set cantidad_actual = cantidad_actual - p_cantidad, updated_at = now(),
         updated_by = coalesce(auth.uid(), updated_by)
   where id = p_stock_id;

  select cantidad_actual into v_nueva from stock_vehiculo where id = v_sv;

  insert into movimientos_stock (
    stock_vehiculo_id, vehiculo_id, vehiculo_destino_id, id_almacen_origen, producto_id, tipo, cantidad,
    cantidad_anterior, cantidad_nueva, motivo, lote, observaciones, usuario_id
  ) values (
    v_sv, p_vehiculo_id, p_vehiculo_id, v_origen.id_almacen, v_origen.id_producto, 'transferencia', p_cantidad,
    v_ant, v_nueva, p_motivo, v_origen.lote, v_obs, auth.uid()
  ) returning id into v_mov;

  return json_build_object(
    'success', true,
    'accion', 'sumado',
    'stock_id', p_stock_id,
    'vehiculo_id', p_vehiculo_id,
    'stock_vehiculo_id', v_sv,
    'lote_vehiculo_id', v_lote_id,
    'movimiento_id', v_mov,
    'cantidad_transferida', p_cantidad,
    'lote', v_origen.lote,
    'fecha_caducidad', v_origen.fecha_caducidad,
    'stock_almacen_restante', v_origen.cantidad_actual - p_cantidad
  );
end;
$$;

-- Baja de unidades de un lote del vehículo (caducado → 'caducidad'; si no, 'salida')
create or replace function public.fn_sv_baja_interna(p_lote_id uuid, p_cantidad integer, p_motivo text)
returns uuid
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_lote  stock_vehiculo_lotes%rowtype;
  v_sv    stock_vehiculo%rowtype;
  v_cant  integer;
  v_nueva integer;
  v_mov   uuid;
begin
  perform fn_exigir_misma_empresa('stock_vehiculo_lotes', p_lote_id);
  select * into v_lote from stock_vehiculo_lotes where id = p_lote_id for update;
  if not found then
    raise exception 'Lote del vehículo no encontrado' using errcode = 'P0002';
  end if;
  select * into v_sv from stock_vehiculo where id = v_lote.stock_vehiculo_id for update;

  v_cant := coalesce(p_cantidad, v_lote.cantidad);
  if v_cant <= 0 or v_cant > v_lote.cantidad then
    raise exception 'Cantidad no válida: % (en el lote hay %)', v_cant, v_lote.cantidad using errcode = '22023';
  end if;

  perform fn_svl_restar(p_lote_id, v_cant);
  select cantidad_actual into v_nueva from stock_vehiculo where id = v_sv.id;

  insert into movimientos_stock (
    stock_vehiculo_id, vehiculo_id, producto_id, tipo, cantidad, cantidad_anterior, cantidad_nueva,
    motivo, lote, usuario_id
  ) values (
    v_sv.id, v_sv.vehiculo_id, v_sv.producto_id,
    case when v_lote.fecha_caducidad < current_date then 'caducidad' else 'salida' end,
    v_cant, v_sv.cantidad_actual, v_nueva, p_motivo, v_lote.lote, auth.uid()
  ) returning id into v_mov;
  return v_mov;
end;
$$;

revoke all on function public.fn_sv_recalcular(uuid) from public, anon, authenticated;
revoke all on function public.fn_svl_tras_cambio() from public, anon, authenticated;
revoke all on function public.fn_sv_lote_inicial() from public, anon, authenticated;
revoke all on function public.fn_sv_espejo_lotes() from public, anon, authenticated;
revoke all on function public.fn_sv_exigir_almacen() from public, anon, authenticated;
revoke all on function public.fn_sv_linea_destino(uuid, uuid) from public, anon, authenticated;
revoke all on function public.fn_svl_restar(uuid, integer) from public, anon, authenticated;
revoke all on function public.fn_sv_transferir_interno(uuid, uuid, integer, text, text, boolean)
  from public, anon, authenticated;
revoke all on function public.fn_sv_baja_interna(uuid, integer, text) from public, anon, authenticated;

-- -------------------------------------------------------------------------------------
-- 5. RPC públicas
-- -------------------------------------------------------------------------------------

-- Firma antigua (web desplegada): ahora escribe en lotes, sin exigir FEFO
create or replace function public.transferir_stock_a_vehiculo(
  p_stock_id uuid,
  p_vehiculo_id uuid,
  p_cantidad numeric,
  p_motivo text,
  p_lote text default null,
  p_fecha_caducidad timestamp without time zone default null
)
returns json
language plpgsql
security definer
set search_path to 'public', 'pg_temp'
as $$
begin
  if p_cantidad is null or p_cantidad <= 0 or p_cantidad <> trunc(p_cantidad) then
    raise exception 'Cantidad no válida: %', p_cantidad using errcode = '22023';
  end if;
  return public.fn_sv_transferir_interno(p_stock_id, p_vehiculo_id, p_cantidad::integer, p_motivo, null, false);
end;
$$;

-- Transferencia con FEFO: si el lote no es el que antes caduca, motivo obligatorio
create or replace function public.fn_transferir_lote_a_vehiculo(
  p_stock_id uuid,
  p_vehiculo_id uuid,
  p_cantidad integer,
  p_motivo text default null,
  p_motivo_no_fefo text default null
)
returns json
language plpgsql
security definer
set search_path to 'public'
as $$
begin
  return fn_sv_transferir_interno(p_stock_id, p_vehiculo_id, p_cantidad, p_motivo, p_motivo_no_fefo, true);
end;
$$;

-- Baja de un lote del vehículo (caducado, roto, consumido fuera de servicio...)
create or replace function public.fn_baja_lote_vehiculo(
  p_lote_id uuid,
  p_cantidad integer default null,
  p_motivo text default null
)
returns json
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_mov uuid;
begin
  perform fn_sv_exigir_almacen();
  v_mov := fn_sv_baja_interna(p_lote_id, p_cantidad, coalesce(nullif(btrim(p_motivo), ''), 'Baja de lote'));
  return json_build_object('success', true, 'movimiento_id', v_mov);
end;
$$;

-- Reponer: baja del lote (caducado) + entrada desde el almacén, todo o nada
create or replace function public.fn_reponer_lote(
  p_lote_id uuid,
  p_stock_id uuid,
  p_cantidad integer default null,
  p_motivo_no_fefo text default null
)
returns json
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_lote     stock_vehiculo_lotes%rowtype;
  v_sv       stock_vehiculo%rowtype;
  v_producto uuid;
  v_baja     uuid;
  v_entrada  json;
begin
  perform fn_sv_exigir_almacen();
  perform fn_exigir_misma_empresa('stock_vehiculo_lotes', p_lote_id);
  select * into v_lote from stock_vehiculo_lotes where id = p_lote_id;
  if not found then
    raise exception 'Lote del vehículo no encontrado' using errcode = 'P0002';
  end if;
  select * into v_sv from stock_vehiculo where id = v_lote.stock_vehiculo_id;
  select id_producto into v_producto from stock where id = p_stock_id;
  if v_producto is distinct from v_sv.producto_id then
    raise exception 'El lote del almacén es de otro producto' using errcode = '22023';
  end if;

  v_baja := fn_sv_baja_interna(p_lote_id, null, 'Reposición: retirada del lote '
                               || coalesce(v_lote.lote, '(sin lote)'));
  v_entrada := fn_sv_transferir_interno(p_stock_id, v_sv.vehiculo_id, coalesce(p_cantidad, v_lote.cantidad),
                                        'Reposición de lote ' || coalesce(v_lote.lote, '(sin lote)'),
                                        p_motivo_no_fefo, true);
  return json_build_object('success', true, 'baja_movimiento_id', v_baja, 'entrada', v_entrada);
end;
$$;

-- Devolver unidades de un lote del vehículo al almacén (conserva lote y caducidad)
create or replace function public.fn_devolver_a_almacen(
  p_lote_id uuid,
  p_almacen_id uuid,
  p_cantidad integer default null,
  p_motivo text default null
)
returns json
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_lote     stock_vehiculo_lotes%rowtype;
  v_sv       stock_vehiculo%rowtype;
  v_cant     integer;
  v_nueva    integer;
  v_stock_id uuid;
  v_mov      uuid;
begin
  perform fn_sv_exigir_almacen();
  perform fn_exigir_misma_empresa('stock_vehiculo_lotes', p_lote_id);
  perform fn_exigir_misma_empresa('almacenes', p_almacen_id);
  if not exists (select 1 from almacenes where id = p_almacen_id) then
    raise exception 'Almacén no encontrado' using errcode = 'P0002';
  end if;

  select * into v_lote from stock_vehiculo_lotes where id = p_lote_id for update;
  if not found then
    raise exception 'Lote del vehículo no encontrado' using errcode = 'P0002';
  end if;
  if v_lote.fecha_caducidad is not null and v_lote.fecha_caducidad < current_date then
    raise exception 'El lote está caducado: dalo de baja en vez de devolverlo' using errcode = '22023';
  end if;
  select * into v_sv from stock_vehiculo where id = v_lote.stock_vehiculo_id for update;

  v_cant := coalesce(p_cantidad, v_lote.cantidad);
  if v_cant <= 0 or v_cant > v_lote.cantidad then
    raise exception 'Cantidad no válida: % (en el lote hay %)', v_cant, v_lote.cantidad using errcode = '22023';
  end if;

  perform fn_svl_restar(p_lote_id, v_cant);
  select cantidad_actual into v_nueva from stock_vehiculo where id = v_sv.id;

  insert into stock (empresa_id, id_almacen, id_producto, cantidad_actual, lote, fecha_caducidad, fecha_entrada,
                     updated_by)
  select a.empresa_id, a.id, v_sv.producto_id, v_cant, v_lote.lote, v_lote.fecha_caducidad, current_date, auth.uid()
    from almacenes a where a.id = p_almacen_id
  on conflict (id_almacen, id_producto, lote, numero_serie)
  do update set cantidad_actual = stock.cantidad_actual + excluded.cantidad_actual,
                fecha_caducidad = coalesce(stock.fecha_caducidad, excluded.fecha_caducidad),
                activo = true, updated_at = now(), updated_by = excluded.updated_by
  returning id into v_stock_id;

  insert into movimientos_stock (
    stock_vehiculo_id, vehiculo_id, id_almacen_destino, producto_id, tipo, cantidad, cantidad_anterior,
    cantidad_nueva, motivo, lote, usuario_id
  ) values (
    v_sv.id, v_sv.vehiculo_id, p_almacen_id, v_sv.producto_id, 'transferencia', v_cant, v_sv.cantidad_actual,
    v_nueva, coalesce(nullif(btrim(p_motivo), ''), 'Devolución al almacén'), v_lote.lote, auth.uid()
  ) returning id into v_mov;

  return json_build_object('success', true, 'stock_id', v_stock_id, 'movimiento_id', v_mov);
end;
$$;

-- Alta o corrección de un lote en el vehículo sin pasar por almacén (sustituye a registrarStockManual)
create or replace function public.fn_registrar_lote_vehiculo(
  p_vehiculo_id uuid,
  p_producto_id uuid,
  p_cantidad integer,
  p_lote text default null,
  p_fecha_caducidad date default null,
  p_motivo text default null
)
returns json
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_sv      uuid;
  v_ant     integer;
  v_nueva   integer;
  v_lote_id uuid;
begin
  perform fn_exigir_misma_empresa('tvehiculos', p_vehiculo_id);
  if coalesce(fn_rol_en(array['admin', 'jefe_mantenimiento', 'tecnico', 'jefe_trafico', 'conductor', 'sanitario']),
              false) = false then
    raise exception 'Permiso denegado' using errcode = '42501';
  end if;
  if p_cantidad is null or p_cantidad <= 0 then
    raise exception 'Cantidad no válida: %', p_cantidad using errcode = '22023';
  end if;

  v_sv := fn_sv_linea_destino(p_vehiculo_id, p_producto_id);
  select cantidad_actual into v_ant from stock_vehiculo where id = v_sv;

  insert into stock_vehiculo_lotes (stock_vehiculo_id, lote, fecha_caducidad, cantidad, updated_by)
  values (v_sv, nullif(btrim(p_lote), ''), p_fecha_caducidad, p_cantidad, auth.uid())
  on conflict (stock_vehiculo_id, lote, fecha_caducidad)
  do update set cantidad = stock_vehiculo_lotes.cantidad + excluded.cantidad, updated_at = now(),
                updated_by = excluded.updated_by
  returning id into v_lote_id;

  select cantidad_actual into v_nueva from stock_vehiculo where id = v_sv;

  insert into movimientos_stock (
    stock_vehiculo_id, vehiculo_id, producto_id, tipo, cantidad, cantidad_anterior, cantidad_nueva, motivo, lote,
    usuario_id
  ) values (
    v_sv, p_vehiculo_id, p_producto_id, 'entrada', p_cantidad, v_ant, v_nueva,
    coalesce(nullif(btrim(p_motivo), ''), 'Alta manual en vehículo'), nullif(btrim(p_lote), ''), auth.uid()
  );

  return json_build_object('success', true, 'stock_vehiculo_id', v_sv, 'lote_vehiculo_id', v_lote_id,
                           'cantidad_anterior', v_ant, 'cantidad_nueva', v_nueva);
end;
$$;

-- Corregir lote, caducidad o cantidad de un lote concreto (edición de caducidad desde el móvil)
create or replace function public.fn_editar_lote_vehiculo(
  p_lote_id uuid,
  p_lote text,
  p_fecha_caducidad date,
  p_cantidad integer
)
returns json
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_lote stock_vehiculo_lotes%rowtype;
  v_sv   stock_vehiculo%rowtype;
  v_nueva integer;
begin
  perform fn_exigir_misma_empresa('stock_vehiculo_lotes', p_lote_id);
  if coalesce(fn_rol_en(array['admin', 'jefe_mantenimiento', 'tecnico', 'jefe_trafico', 'conductor', 'sanitario']),
              false) = false then
    raise exception 'Permiso denegado' using errcode = '42501';
  end if;
  if p_cantidad is null or p_cantidad < 0 then
    raise exception 'Cantidad no válida: %', p_cantidad using errcode = '22023';
  end if;

  select * into v_lote from stock_vehiculo_lotes where id = p_lote_id for update;
  if not found then
    raise exception 'Lote del vehículo no encontrado' using errcode = 'P0002';
  end if;
  select * into v_sv from stock_vehiculo where id = v_lote.stock_vehiculo_id for update;

  begin
    update stock_vehiculo_lotes
       set lote = nullif(btrim(p_lote), ''), fecha_caducidad = p_fecha_caducidad, cantidad = p_cantidad,
           updated_at = now(), updated_by = auth.uid()
     where id = p_lote_id;
  exception when unique_violation then
    raise exception 'Ya existe ese lote con esa caducidad en la línea' using errcode = '23505';
  end;

  select cantidad_actual into v_nueva from stock_vehiculo where id = v_sv.id;
  if v_nueva <> v_sv.cantidad_actual then
    insert into movimientos_stock (
      stock_vehiculo_id, vehiculo_id, producto_id, tipo, cantidad, cantidad_anterior, cantidad_nueva, motivo, lote,
      usuario_id
    ) values (
      v_sv.id, v_sv.vehiculo_id, v_sv.producto_id, 'ajuste', abs(v_nueva - v_sv.cantidad_actual),
      v_sv.cantidad_actual, v_nueva, 'Corrección de lote', nullif(btrim(p_lote), ''), auth.uid()
    );
  end if;
  return json_build_object('success', true, 'cantidad_anterior', v_sv.cantidad_actual, 'cantidad_nueva', v_nueva);
end;
$$;

revoke all on function public.fn_lote_fefo(uuid, uuid) from public, anon;
revoke all on function public.fn_transferir_lote_a_vehiculo(uuid, uuid, integer, text, text) from public, anon;
revoke all on function public.fn_baja_lote_vehiculo(uuid, integer, text) from public, anon;
revoke all on function public.fn_reponer_lote(uuid, uuid, integer, text) from public, anon;
revoke all on function public.fn_devolver_a_almacen(uuid, uuid, integer, text) from public, anon;
revoke all on function public.fn_registrar_lote_vehiculo(uuid, uuid, integer, text, date, text) from public, anon;
revoke all on function public.fn_editar_lote_vehiculo(uuid, text, date, integer) from public, anon;

grant execute on function public.fn_lote_fefo(uuid, uuid) to authenticated;
grant execute on function public.fn_transferir_lote_a_vehiculo(uuid, uuid, integer, text, text) to authenticated;
grant execute on function public.fn_baja_lote_vehiculo(uuid, integer, text) to authenticated;
grant execute on function public.fn_reponer_lote(uuid, uuid, integer, text) to authenticated;
grant execute on function public.fn_devolver_a_almacen(uuid, uuid, integer, text) to authenticated;
grant execute on function public.fn_registrar_lote_vehiculo(uuid, uuid, integer, text, date, text) to authenticated;
grant execute on function public.fn_editar_lote_vehiculo(uuid, text, date, integer) to authenticated;
