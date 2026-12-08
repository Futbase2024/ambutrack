-- =============================================================================
-- Cupos anuales de días por motivo (vacaciones, asuntos propios, ...)
--
-- 1. tipos_ausencia.dias_anuales: días por defecto de la empresa (convenio).
--    NULL = sin límite (bajas, formación...).
-- 2. cupos_ausencia_personal: ajuste por trabajador, año y motivo.
-- 3. fn_dias_laborables: lunes a viernes menos festivos de la empresa.
-- 4. fn_saldos_ausencia: saldo por motivo (totales, aprobados, pendientes,
--    disponibles) de un trabajador en un año. Lo usan web y móvil.
-- =============================================================================

-- 1. Días por defecto de la empresa por motivo -------------------------------
alter table public.tipos_ausencia
  add column if not exists dias_anuales integer check (dias_anuales is null or dias_anuales >= 0);

comment on column public.tipos_ausencia.dias_anuales is
  'Días laborables al año por defecto (convenio). NULL = sin límite';

-- Vacaciones: 22 días laborables por defecto
update public.tipos_ausencia
   set dias_anuales = 22
 where lower(nombre) = 'vacaciones' and dias_anuales is null;

-- 2. Ajuste por trabajador, año y motivo -------------------------------------
create table if not exists public.cupos_ausencia_personal (
  id                uuid primary key default gen_random_uuid(),
  empresa_id        uuid not null references public.empresas(id),
  id_personal       uuid not null references public.tpersonal(id) on delete cascade,
  id_tipo_ausencia  uuid not null references public.tipos_ausencia(id) on delete cascade,
  anio              integer not null check (anio between 2000 and 2100),
  dias              integer not null check (dias >= 0),
  observaciones     text,
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now(),
  constraint cupos_ausencia_personal_unico unique (id_personal, id_tipo_ausencia, anio)
);

comment on table public.cupos_ausencia_personal is
  'Días anuales por trabajador, año y motivo; si no hay fila vale tipos_ausencia.dias_anuales';

create index if not exists idx_cupos_ausencia_personal_personal_anio
  on public.cupos_ausencia_personal (id_personal, anio);
create index if not exists idx_cupos_ausencia_personal_tipo
  on public.cupos_ausencia_personal (id_tipo_ausencia);

create trigger trg_00_empresa
  before insert on public.cupos_ausencia_personal
  for each row execute function public.fn_set_empresa_id('tpersonal', 'id_personal');

create or replace function public.fn_cupos_ausencia_updated_at()
returns trigger language plpgsql set search_path = public as $$
begin
  new.updated_at := now();
  return new;
end $$;

create trigger trg_cupos_ausencia_updated_at
  before update on public.cupos_ausencia_personal
  for each row execute function public.fn_cupos_ausencia_updated_at();

create trigger trg_audit_cupos_ausencia_personal
  after insert or update or delete on public.cupos_ausencia_personal
  for each row execute function public.fn_audit_row();

alter table public.cupos_ausencia_personal enable row level security;

create policy p_empresa on public.cupos_ausencia_personal
  as restrictive for all to authenticated
  using (empresa_id = (select public.fn_mi_empresa_id()))
  with check (empresa_id = (select public.fn_mi_empresa_id()));

create policy cupos_ausencia_select on public.cupos_ausencia_personal
  for select to authenticated
  using (id_personal = public.fn_mi_personal_id() or public.fn_puede_ver_personal());

create policy cupos_ausencia_insert on public.cupos_ausencia_personal
  for insert to authenticated with check (public.fn_es_gestor_personal());

create policy cupos_ausencia_update on public.cupos_ausencia_personal
  for update to authenticated
  using (public.fn_es_gestor_personal()) with check (public.fn_es_gestor_personal());

create policy cupos_ausencia_delete on public.cupos_ausencia_personal
  for delete to authenticated using (public.fn_es_gestor_personal());

-- 3. Días laborables (L-V menos festivos de la empresa) -----------------------
create or replace function public.fn_dias_laborables(p_desde date, p_hasta date, p_empresa_id uuid default null)
returns integer
language sql stable security invoker set search_path = public as $$
  select count(*)::integer
    from generate_series(p_desde, p_hasta, interval '1 day') as g(d)
   where extract(isodow from g.d) < 6
     and not exists (
       select 1 from public.excepciones_calendario e
        where e.activo
          and upper(e.tipo) = 'FESTIVO'
          and e.empresa_id = coalesce(p_empresa_id, (select public.fn_mi_empresa_id()))
          and (e.fecha = g.d::date
               or (e.repetir_anualmente
                   and extract(month from e.fecha) = extract(month from g.d)
                   and extract(day from e.fecha) = extract(day from g.d)))
     );
$$;

comment on function public.fn_dias_laborables(date, date, uuid) is
  'Días laborables (lunes a viernes sin festivos de la empresa) entre dos fechas, ambas incluidas';

-- 4. Saldos por motivo -------------------------------------------------------
create or replace function public.fn_saldos_ausencia(
  p_personal_id uuid default null,
  p_anio integer default null
)
returns table (
  id_tipo_ausencia uuid,
  nombre text,
  es_vacaciones boolean,
  dias_totales integer,
  dias_aprobados integer,
  dias_pendientes integer,
  dias_disponibles integer,
  ajustado boolean
)
language sql stable security invoker set search_path = public as $$
  with params as (
    select p.id as pid, p.empresa_id as emp,
           coalesce(p_anio, extract(year from (now() at time zone 'Europe/Madrid'))::int) as anio
      from public.tpersonal p
     where p.id = coalesce(p_personal_id, public.fn_mi_personal_id())
  ),
  rango as (
    select pid, emp, anio, make_date(anio, 1, 1) as ini, make_date(anio, 12, 31) as fin from params
  ),
  tipos as (
    select t.id, t.nombre::text as nombre, lower(t.nombre) = 'vacaciones' as es_vac,
           coalesce(c.dias, t.dias_anuales) as total, c.id is not null as ajustado
      from public.tipos_ausencia t
      cross join rango r
      left join public.cupos_ausencia_personal c
        on c.id_tipo_ausencia = t.id and c.id_personal = r.pid and c.anio = r.anio
     where t.activo and t.empresa_id = r.emp and coalesce(c.dias, t.dias_anuales) is not null
  ),
  -- Solicitudes del año (recortadas al año) con su estado normalizado
  solicitudes as (
    select t.id as tipo_id, lower(a.estado) as estado,
           public.fn_dias_laborables(greatest(a.fecha_inicio::date, r.ini), least(a.fecha_fin::date, r.fin), r.emp) as dias
      from public.ausencias a
      join tipos t on t.id = a.id_tipo_ausencia
      cross join rango r
     where a.id_personal = r.pid and a.activo
       and a.fecha_inicio::date <= r.fin and a.fecha_fin::date >= r.ini
    union all
    select t.id, lower(v.estado),
           public.fn_dias_laborables(greatest(v.fecha_inicio::date, r.ini), least(v.fecha_fin::date, r.fin), r.emp)
      from public.vacaciones v
      join tipos t on t.es_vac
      cross join rango r
     where v.id_personal = r.pid and v.activo
       and v.fecha_inicio::date <= r.fin and v.fecha_fin::date >= r.ini
  )
  select t.id, t.nombre, t.es_vac, t.total,
         coalesce(sum(s.dias) filter (where s.estado = 'aprobada'), 0)::int,
         coalesce(sum(s.dias) filter (where s.estado = 'pendiente'), 0)::int,
         (t.total - coalesce(sum(s.dias) filter (where s.estado in ('aprobada', 'pendiente')), 0))::int,
         t.ajustado
    from tipos t
    left join solicitudes s on s.tipo_id = t.id
   group by t.id, t.nombre, t.es_vac, t.total, t.ajustado
   order by t.es_vac desc, t.nombre;
$$;

comment on function public.fn_saldos_ausencia(uuid, integer) is
  'Saldo anual por motivo con cupo: totales (ajuste del trabajador o defecto de empresa), aprobados, pendientes y disponibles (laborables)';

grant execute on function public.fn_dias_laborables(date, date, uuid) to authenticated;
grant execute on function public.fn_saldos_ausencia(uuid, integer) to authenticated;
