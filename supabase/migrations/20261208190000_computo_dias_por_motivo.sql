-- Cómputo de días por motivo: laborables (L-V sin festivos) o naturales (días seguidos)
-- Cada empresa elige el cómputo de cada motivo (tipos_ausencia).

alter table public.tipos_ausencia
  add column if not exists computo_dias text not null default 'laborables';

alter table public.tipos_ausencia
  drop constraint if exists tipos_ausencia_computo_dias_check;
alter table public.tipos_ausencia
  add constraint tipos_ausencia_computo_dias_check check (computo_dias in ('laborables', 'naturales'));

comment on column public.tipos_ausencia.computo_dias is
  'Cómo se cuentan los días del motivo: laborables (L-V sin festivos de la empresa) o naturales';

-- Días entre dos fechas (ambas incluidas) según el cómputo
create or replace function public.fn_dias_computables(
  p_desde date,
  p_hasta date,
  p_computo text default 'laborables',
  p_empresa_id uuid default null
)
returns integer
language sql
stable
set search_path to 'public'
as $function$
  select case
           when p_hasta < p_desde then 0
           when p_computo = 'naturales' then (p_hasta - p_desde + 1)
           else public.fn_dias_laborables(p_desde, p_hasta, p_empresa_id)
         end;
$function$;

grant execute on function public.fn_dias_computables(date, date, text, uuid) to authenticated;

-- Saldos: ahora cuentan con el cómputo de cada motivo y lo devuelven
drop function if exists public.fn_saldos_ausencia(uuid, integer);

create function public.fn_saldos_ausencia(p_personal_id uuid default null, p_anio integer default null)
returns table(
  id_tipo_ausencia uuid,
  nombre text,
  es_vacaciones boolean,
  dias_totales integer,
  dias_aprobados integer,
  dias_pendientes integer,
  dias_disponibles integer,
  ajustado boolean,
  computo_dias text
)
language sql
stable
set search_path to 'public'
as $function$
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
           coalesce(c.dias, t.dias_anuales) as total, c.id is not null as ajustado,
           t.computo_dias as computo
      from public.tipos_ausencia t
      cross join rango r
      left join public.cupos_ausencia_personal c
        on c.id_tipo_ausencia = t.id and c.id_personal = r.pid and c.anio = r.anio
     where t.activo and t.empresa_id = r.emp and coalesce(c.dias, t.dias_anuales) is not null
  ),
  solicitudes as (
    select t.id as tipo_id, lower(a.estado) as estado,
           public.fn_dias_computables(greatest(a.fecha_inicio::date, r.ini), least(a.fecha_fin::date, r.fin),
                                      t.computo, r.emp) as dias
      from public.ausencias a
      join tipos t on t.id = a.id_tipo_ausencia
      cross join rango r
     where a.id_personal = r.pid and a.activo
       and a.fecha_inicio::date <= r.fin and a.fecha_fin::date >= r.ini
    union all
    select t.id, lower(v.estado),
           public.fn_dias_computables(greatest(v.fecha_inicio::date, r.ini), least(v.fecha_fin::date, r.fin),
                                      t.computo, r.emp)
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
         t.ajustado,
         t.computo
    from tipos t
    left join solicitudes s on s.tipo_id = t.id
   group by t.id, t.nombre, t.es_vac, t.total, t.ajustado, t.computo
   order by t.es_vac desc, t.nombre;
$function$;

grant execute on function public.fn_saldos_ausencia(uuid, integer) to authenticated;

-- Cómputo del motivo 'Vacaciones' de una empresa (laborables si no existe)
create or replace function public.fn_computo_vacaciones(p_empresa_id uuid)
returns text
language sql
stable
set search_path to 'public'
as $function$
  select coalesce(
    (select t.computo_dias from public.tipos_ausencia t
      where t.empresa_id = p_empresa_id and lower(t.nombre) = 'vacaciones' and t.activo
      limit 1),
    'laborables');
$function$;

-- vacaciones.dias_solicitados siempre lo calcula la BD (mismo número en web y móvil)
create or replace function public.fn_vacaciones_dias_solicitados()
returns trigger
language plpgsql
set search_path to 'public'
as $function$
begin
  new.dias_solicitados := public.fn_dias_computables(
    new.fecha_inicio::date,
    new.fecha_fin::date,
    public.fn_computo_vacaciones(new.empresa_id),
    new.empresa_id
  );
  return new;
end;
$function$;

-- Nombre posterior a trg_00_empresa: se ejecuta con empresa_id ya rellenado
drop trigger if exists trg_10_vacaciones_dias on public.vacaciones;
create trigger trg_10_vacaciones_dias
  before insert or update of fecha_inicio, fecha_fin, dias_solicitados, empresa_id on public.vacaciones
  for each row execute function public.fn_vacaciones_dias_solicitados();

-- Si una empresa cambia el cómputo de 'Vacaciones', recalcular sus solicitudes
create or replace function public.fn_tipos_ausencia_recalcular_vacaciones()
returns trigger
language plpgsql
set search_path to 'public'
as $function$
begin
  if lower(new.nombre) = 'vacaciones' then
    update public.vacaciones v
       set dias_solicitados = v.dias_solicitados
     where v.empresa_id = new.empresa_id;
  end if;
  return new;
end;
$function$;

drop trigger if exists trg_tipos_ausencia_computo on public.tipos_ausencia;
create trigger trg_tipos_ausencia_computo
  after update of computo_dias on public.tipos_ausencia
  for each row
  when (old.computo_dias is distinct from new.computo_dias)
  execute function public.fn_tipos_ausencia_recalcular_vacaciones();

-- Recalcular las vacaciones existentes con el cómputo de su empresa
update public.vacaciones v
   set dias_solicitados = public.fn_dias_computables(
         v.fecha_inicio::date, v.fecha_fin::date, public.fn_computo_vacaciones(v.empresa_id), v.empresa_id)
 where v.dias_solicitados is distinct from public.fn_dias_computables(
         v.fecha_inicio::date, v.fecha_fin::date, public.fn_computo_vacaciones(v.empresa_id), v.empresa_id);
