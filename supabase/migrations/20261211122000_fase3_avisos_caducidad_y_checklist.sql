-- Material y caducidades · Fase 3
-- 1) Aviso diario (push + campana) a admin / jefe de mantenimiento / responsable de farmacia de los lotes
--    que caducan en ≤30 días, ≤7 días o ya caducados (vehículos y almacén). Cada lote se avisa una vez por umbral.
-- 2) Checklist → reposición: un ítem del checklist enlazado a un producto y marcado "ausente" crea la solicitud.

-- ------------------------------------------------------------------ 1. Avisos de caducidad
create table if not exists public.material_caducidad_avisos (
  id uuid primary key default gen_random_uuid(),
  empresa_id uuid not null references public.empresas(id) on delete cascade,
  clave text not null unique,
  created_at timestamptz not null default now()
);
alter table public.material_caducidad_avisos enable row level security;
drop trigger if exists trg_00_empresa on public.material_caducidad_avisos;
create trigger trg_00_empresa before insert on public.material_caducidad_avisos
  for each row execute function public.fn_set_empresa_id();
drop policy if exists p_empresa on public.material_caducidad_avisos;
create policy p_empresa on public.material_caducidad_avisos as restrictive for all
  using (empresa_id = (select public.fn_mi_empresa_id()));
create index if not exists material_caducidad_avisos_empresa_idx
  on public.material_caducidad_avisos (empresa_id, created_at desc);

create or replace function public.fn_material_caducidad_avisos()
returns integer
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_hoy   date := (now() at time zone 'Europe/Madrid')::date;
  v_emp   uuid;
  v_n     int;
  v_cad   int;
  v_txt   text;
  v_total int := 0;
begin
  if auth.uid() is not null
     and not public.fn_rol_en(array['admin', 'jefe_mantenimiento', 'responsable_farmacia']) then
    raise exception 'No tienes permiso para lanzar los avisos de caducidad' using errcode = '42501';
  end if;
  perform pg_advisory_xact_lock(hashtext('fn_material_caducidad_avisos'));

  drop table if exists _cad_candidatos;
  create temp table _cad_candidatos on commit drop as
  with lotes as (
    select l.empresa_id, l.id, 'veh' as ambito, v.matricula as origen, p.nombre as producto, l.lote,
           l.fecha_caducidad, (l.fecha_caducidad - v_hoy) as dias, l.cantidad
      from stock_vehiculo_lotes l
      join stock_vehiculo sv on sv.id = l.stock_vehiculo_id
      join tvehiculos v on v.id = sv.vehiculo_id
      join productos p on p.id = sv.producto_id
     where l.cantidad > 0 and l.fecha_caducidad is not null and not sv.excluido
       and coalesce(v.estado, '') <> 'baja'
    union all
    select s.empresa_id, s.id, 'alm', coalesce(a.nombre, 'Almacén'), p.nombre, s.lote,
           s.fecha_caducidad, (s.fecha_caducidad - v_hoy), (s.cantidad_actual - coalesce(s.cantidad_reservada, 0))::int
      from stock s
      join productos p on p.id = s.id_producto
      left join almacenes a on a.id = s.id_almacen
     where s.activo and s.fecha_caducidad is not null
       and s.cantidad_actual - coalesce(s.cantidad_reservada, 0) > 0
  )
  select l.*,
         case when l.dias < 0 then 'caducado' when l.dias <= 7 then '7' else '30' end as umbral,
         'cad:' || l.ambito || ':' || l.id || ':' || l.fecha_caducidad || ':'
           || case when l.dias < 0 then 'caducado' when l.dias <= 7 then '7' else '30' end as clave
    from lotes l
   where l.dias <= 30;

  for v_emp in select distinct empresa_id from _cad_candidatos where empresa_id is not null loop
    with nuevos as (
      insert into material_caducidad_avisos (empresa_id, clave)
      select c.empresa_id, c.clave from _cad_candidatos c where c.empresa_id = v_emp
      on conflict (clave) do nothing
      returning clave
    )
    select count(*),
           count(*) filter (where c.dias < 0),
           string_agg(
             c.origen || ' · ' || c.producto
               || coalesce(' (lote ' || nullif(btrim(c.lote), '') || ')', '') || ': '
               || case when c.dias < 0 then 'caducado'
                       when c.dias = 0 then 'caduca hoy'
                       else 'caduca en ' || c.dias || ' días' end,
             E'\n' order by c.dias, c.origen)
      into v_n, v_cad, v_txt
      from nuevos n join _cad_candidatos c on c.clave = n.clave;

    if v_n > 0 then
      perform public.fn_notificar_por_roles(
        array['admin', 'jefe_mantenimiento', 'responsable_farmacia'],
        'alerta',
        '💊 Caducidades: ' || v_n || case when v_n = 1 then ' lote' else ' lotes' end
          || case when v_cad > 0 then ' (' || v_cad || ' caducados)' else '' end,
        left(v_txt, 600),
        'caducidades_material',
        null,
        jsonb_build_object('lotes', v_n, 'caducados', v_cad),
        null,
        v_emp);
      v_total := v_total + v_n;
    end if;
  end loop;
  return v_total;
end;
$$;

revoke all on function public.fn_material_caducidad_avisos() from public, anon;
grant execute on function public.fn_material_caducidad_avisos() to authenticated, service_role;

-- 06:15 UTC = 07:15 (invierno) / 08:15 (verano) en Madrid
select cron.unschedule('avisos-caducidad-material')
 where exists (select 1 from cron.job where jobname = 'avisos-caducidad-material');
select cron.schedule('avisos-caducidad-material', '15 6 * * *', 'select public.fn_material_caducidad_avisos();');

-- ------------------------------------------------------------------ 2. Checklist → reposición
alter table public.plantilla_checklist_vehiculo
  add column if not exists producto_id uuid references public.productos(id) on delete set null;
comment on column public.plantilla_checklist_vehiculo.producto_id is
  'Producto del catálogo que representa este ítem: si se marca ausente en un checklist se pide reposición';

-- Enlace inicial: ítems de material cuyo nombre (sin tildes ni mayúsculas) coincide con un único producto
with normal as (
  select c.id, lower(translate(btrim(c.item_nombre), 'ÁÉÍÓÚáéíóúÜüÑñ', 'AEIOUaeiouUuNn')) as n
    from plantilla_checklist_vehiculo c
   where c.producto_id is null and c.categoria <> 'documentacion'
), prod as (
  select lower(translate(btrim(p.nombre), 'ÁÉÍÓÚáéíóúÜüÑñ', 'AEIOUaeiouUuNn')) as n, min(p.id::text)::uuid as id, count(*) as k
    from productos p
   where p.activo is not false
   group by 1
)
update plantilla_checklist_vehiculo c
   set producto_id = prod.id
  from normal join prod on prod.n = normal.n and prod.k = 1
 where c.id = normal.id;

create or replace function public.fn_checklist_ausente_solicita()
returns trigger
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_ck       record;
  v_producto uuid;
begin
  if new.resultado is distinct from 'ausente' or auth.uid() is null then
    return null;
  end if;
  select c.vehiculo_id, c.tipo, c.fecha_realizacion, c.empresa_id into v_ck
    from checklists_vehiculo c where c.id = new.checklist_id;
  if v_ck.vehiculo_id is null then
    return null;
  end if;

  select p.producto_id into v_producto
    from plantilla_checklist_vehiculo p
   where p.producto_id is not null
     and p.empresa_id is not distinct from v_ck.empresa_id
     and p.tipo_checklist = v_ck.tipo
     and p.categoria = new.categoria
     and p.item_nombre = new.item_nombre
   limit 1;
  if v_producto is null then
    return null;
  end if;

  begin
    perform public.fn_solicitar_reposicion(
      v_ck.vehiculo_id,
      v_producto,
      greatest(coalesce(new.cantidad_requerida, 1), 1),
      'falta',
      'Ausente en el checklist ' || coalesce(v_ck.tipo, '') || ' del '
        || to_char(coalesce(v_ck.fecha_realizacion, now()) at time zone 'Europe/Madrid', 'DD/MM/YYYY HH24:MI')
        || coalesce(' · ' || nullif(btrim(new.observaciones), ''), ''));
  exception when others then
    -- Ya pendiente u otro problema: el checklist se guarda igualmente
    raise notice 'Checklist % · % sin solicitud automática: %', new.checklist_id, new.item_nombre, sqlerrm;
  end;
  return null;
end;
$$;

drop trigger if exists trg_checklist_ausente_solicita on public.items_checklist_vehiculo;
create trigger trg_checklist_ausente_solicita
  after insert on public.items_checklist_vehiculo
  for each row execute function public.fn_checklist_ausente_solicita();
