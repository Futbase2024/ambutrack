-- Encuestas de satisfacción del paciente (auditoría 3.6)
-- Plan: docs/plans/encuestas_satisfaccion_paciente.md
--
-- La tripulación recoge la valoración en el móvil al finalizar el traslado.
-- Una encuesta por traslado. Escritura solo por fn_registrar_encuesta_satisfaccion;
-- el informe web usa fn_informe_satisfaccion.

-- ---------------------------------------------------------------- Tabla
create table if not exists public.encuestas_satisfaccion (
  id                 uuid primary key default gen_random_uuid(),
  empresa_id         uuid not null,
  traslado_id        uuid not null references public.traslados(id) on delete cascade,
  vehiculo_id        uuid references public.tvehiculos(id) on delete set null,
  fecha_servicio     date not null,
  rechazada          boolean not null default false,
  respondida_por     text check (respondida_por in ('paciente', 'acompanante')),
  puntualidad        smallint check (puntualidad between 1 and 5),
  trato              smallint check (trato between 1 and 5),
  confort            smallint check (confort between 1 and 5),
  limpieza           smallint check (limpieza between 1 and 5),
  valoracion_global  smallint check (valoracion_global between 1 and 5),
  recomendacion      smallint check (recomendacion between 0 and 10),
  comentario         text check (char_length(comentario) <= 1000),
  registrado_por     uuid not null default auth.uid(),
  created_at         timestamptz not null default now(),
  constraint encuestas_satisfaccion_respuesta_check check (
    (rechazada and respondida_por is null and puntualidad is null and trato is null and confort is null
       and limpieza is null and valoracion_global is null and recomendacion is null and comentario is null)
    or
    (not rechazada and respondida_por is not null and puntualidad is not null and trato is not null
       and confort is not null and limpieza is not null and valoracion_global is not null
       and recomendacion is not null)
  )
);

create unique index if not exists encuestas_satisfaccion_traslado_uidx
  on public.encuestas_satisfaccion (traslado_id);
create index if not exists encuestas_satisfaccion_empresa_fecha_idx
  on public.encuestas_satisfaccion (empresa_id, fecha_servicio);
create index if not exists encuestas_satisfaccion_vehiculo_idx
  on public.encuestas_satisfaccion (vehiculo_id) where vehiculo_id is not null;

drop trigger if exists trg_00_empresa on public.encuestas_satisfaccion;
create trigger trg_00_empresa before insert on public.encuestas_satisfaccion
  for each row execute function fn_set_empresa_id('traslados', 'traslado_id');

alter table public.encuestas_satisfaccion enable row level security;

-- Solo lectura por la API: las escrituras van por fn_registrar_encuesta_satisfaccion
drop policy if exists p_empresa on public.encuestas_satisfaccion;
create policy p_empresa on public.encuestas_satisfaccion as restrictive for all
  using (empresa_id = (select fn_mi_empresa_id()))
  with check (empresa_id = (select fn_mi_empresa_id()));

-- Gestión ve todas las de su empresa; la tripulación, las de sus traslados
drop policy if exists encuestas_satisfaccion_select on public.encuestas_satisfaccion;
create policy encuestas_satisfaccion_select on public.encuestas_satisfaccion for select to authenticated
  using (
    (select fn_rol_en(array['admin', 'jefe_trafico', 'coordinador']))
    or registrado_por = (select auth.uid())
    or exists (
      select 1 from public.traslados t
       where t.id = encuestas_satisfaccion.traslado_id
         and (t.id_conductor = (select fn_mi_personal_id())
              or (select fn_mi_personal_id()) = any (t.personal_asignado))
    )
  );

revoke all on public.encuestas_satisfaccion from anon;
revoke insert, update, delete on public.encuestas_satisfaccion from authenticated;
grant select on public.encuestas_satisfaccion to authenticated;

-- ---------------------------------------------------------------- Registro (móvil)
create or replace function public.fn_registrar_encuesta_satisfaccion(
  p_traslado_id      uuid,
  p_rechazada        boolean,
  p_respondida_por   text default null,
  p_puntualidad      integer default null,
  p_trato            integer default null,
  p_confort          integer default null,
  p_limpieza         integer default null,
  p_valoracion_global integer default null,
  p_recomendacion    integer default null,
  p_comentario       text default null
) returns json
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_t   traslados%rowtype;
  v_yo  uuid := fn_mi_personal_id();
  v_row encuestas_satisfaccion%rowtype;
begin
  if auth.uid() is null then
    raise exception 'Permiso denegado' using errcode = '42501';
  end if;
  perform fn_exigir_misma_empresa('traslados', p_traslado_id);
  select * into v_t from traslados where id = p_traslado_id;
  if v_t.id is null then
    raise exception 'Traslado no encontrado' using errcode = 'P0002';
  end if;
  if not (coalesce(v_t.id_conductor = v_yo, false)
          or coalesce(v_yo = any (v_t.personal_asignado), false)
          or fn_rol_en(array['admin', 'jefe_trafico', 'coordinador'])) then
    raise exception 'Solo la tripulación del traslado puede registrar la encuesta' using errcode = '42501';
  end if;
  if v_t.estado is distinct from 'finalizado' then
    raise exception 'Solo se puede valorar un traslado finalizado' using errcode = '22023';
  end if;
  if exists (select 1 from encuestas_satisfaccion where traslado_id = p_traslado_id) then
    raise exception 'Este traslado ya tiene una encuesta registrada' using errcode = '23505';
  end if;

  if coalesce(p_rechazada, false) then
    insert into encuestas_satisfaccion (traslado_id, vehiculo_id, fecha_servicio, rechazada)
    values (p_traslado_id, v_t.id_vehiculo, coalesce(v_t.fecha, current_date), true)
    returning * into v_row;
  else
    if p_respondida_por is null or p_respondida_por not in ('paciente', 'acompanante') then
      raise exception 'Indica quién responde (paciente o acompañante)' using errcode = '22023';
    end if;
    if p_puntualidad is null or p_trato is null or p_confort is null or p_limpieza is null
       or p_valoracion_global is null or p_recomendacion is null then
      raise exception 'Faltan puntuaciones por completar' using errcode = '22023';
    end if;
    if least(p_puntualidad, p_trato, p_confort, p_limpieza, p_valoracion_global) < 1
       or greatest(p_puntualidad, p_trato, p_confort, p_limpieza, p_valoracion_global) > 5
       or p_recomendacion not between 0 and 10 then
      raise exception 'Puntuación fuera de rango' using errcode = '22023';
    end if;
    insert into encuestas_satisfaccion (traslado_id, vehiculo_id, fecha_servicio, rechazada, respondida_por,
                                        puntualidad, trato, confort, limpieza, valoracion_global,
                                        recomendacion, comentario)
    values (p_traslado_id, v_t.id_vehiculo, coalesce(v_t.fecha, current_date), false, p_respondida_por,
            p_puntualidad, p_trato, p_confort, p_limpieza, p_valoracion_global, p_recomendacion,
            nullif(left(btrim(coalesce(p_comentario, '')), 1000), ''))
    returning * into v_row;
  end if;

  return row_to_json(v_row);
exception
  when unique_violation then
    raise exception 'Este traslado ya tiene una encuesta registrada' using errcode = '23505';
end;
$$;

-- ---------------------------------------------------------------- Informe (web)
-- Agregados del periodo [p_desde, p_hasta] por fecha del servicio
create or replace function public.fn_informe_satisfaccion(p_desde date, p_hasta date)
returns json
language plpgsql
stable
security definer
set search_path to 'public'
as $$
declare
  v_empresa uuid := fn_mi_empresa_id();
  v_res json;
begin
  if auth.uid() is null or not fn_rol_en(array['admin', 'jefe_trafico', 'coordinador']) then
    raise exception 'Permiso denegado' using errcode = '42501';
  end if;
  if p_desde is null or p_hasta is null or p_desde > p_hasta then
    raise exception 'Periodo no válido' using errcode = '22023';
  end if;
  if p_hasta - p_desde > 1100 then
    raise exception 'El periodo no puede superar los 3 años' using errcode = '22023';
  end if;

  with enc as (
    select e.*, coalesce(upper(v.matricula), 'SIN VEHÍCULO') as matricula
      from encuestas_satisfaccion e
      left join tvehiculos v on v.id = e.vehiculo_id
     where e.empresa_id = v_empresa and e.fecha_servicio between p_desde and p_hasta
  ),
  fin as (
    select t.fecha, t.id_vehiculo
      from traslados t
     where t.empresa_id = v_empresa and t.estado = 'finalizado' and t.fecha between p_desde and p_hasta
  ),
  mes_fin as (
    select to_char(fecha, 'YYYY-MM') as mes, count(*) as finalizados from fin group by 1
  ),
  mes_enc as (
    select to_char(fecha_servicio, 'YYYY-MM') as mes,
           count(*) filter (where not rechazada) as encuestas,
           count(*) filter (where rechazada) as rechazadas,
           round(avg(valoracion_global), 2) as media_global,
           count(*) filter (where recomendacion >= 9) as promotores,
           count(*) filter (where recomendacion <= 6) as detractores
      from enc group by 1
  ),
  veh_fin as (
    select id_vehiculo, count(*) as finalizados from fin group by 1
  )
  select json_build_object(
    'resumen', (
      select json_build_object(
        'traslados_finalizados', (select count(*) from fin),
        'encuestas', count(*) filter (where not rechazada),
        'rechazadas', count(*) filter (where rechazada),
        'media_global', round(avg(valoracion_global), 2),
        'media_puntualidad', round(avg(puntualidad), 2),
        'media_trato', round(avg(trato), 2),
        'media_confort', round(avg(confort), 2),
        'media_limpieza', round(avg(limpieza), 2),
        'promotores', count(*) filter (where recomendacion >= 9),
        'pasivos', count(*) filter (where recomendacion between 7 and 8),
        'detractores', count(*) filter (where recomendacion <= 6),
        'respondidas_paciente', count(*) filter (where respondida_por = 'paciente'),
        'respondidas_acompanante', count(*) filter (where respondida_por = 'acompanante')
      ) from enc
    ),
    'por_mes', coalesce((
      select json_agg(json_build_object(
               'mes', m.mes,
               'finalizados', coalesce(f.finalizados, 0),
               'encuestas', coalesce(m2.encuestas, 0),
               'rechazadas', coalesce(m2.rechazadas, 0),
               'media_global', m2.media_global,
               'promotores', coalesce(m2.promotores, 0),
               'detractores', coalesce(m2.detractores, 0)
             ) order by m.mes)
        from (select mes from mes_fin union select mes from mes_enc) m
        left join mes_fin f on f.mes = m.mes
        left join mes_enc m2 on m2.mes = m.mes
    ), '[]'::json),
    'por_vehiculo', coalesce((
      select json_agg(x order by x.encuestas desc, x.matricula)
        from (
          select e.vehiculo_id, min(e.matricula) as matricula,
                 coalesce(max(vf.finalizados), 0) as finalizados,
                 count(*) filter (where not e.rechazada) as encuestas,
                 count(*) filter (where e.rechazada) as rechazadas,
                 round(avg(e.valoracion_global), 2) as media_global,
                 round(avg(e.puntualidad), 2) as media_puntualidad,
                 round(avg(e.trato), 2) as media_trato,
                 round(avg(e.confort), 2) as media_confort,
                 round(avg(e.limpieza), 2) as media_limpieza,
                 count(*) filter (where e.recomendacion >= 9) as promotores,
                 count(*) filter (where e.recomendacion <= 6) as detractores
            from enc e
            left join veh_fin vf on vf.id_vehiculo = e.vehiculo_id
           group by e.vehiculo_id
        ) x
    ), '[]'::json),
    'comentarios', coalesce((
      select json_agg(c order by c.created_at desc)
        from (
          select id, fecha_servicio, matricula, valoracion_global, recomendacion, respondida_por,
                 comentario, created_at
            from enc
           where comentario is not null
           order by created_at desc
           limit 30
        ) c
    ), '[]'::json)
  ) into v_res;

  return v_res;
end;
$$;

revoke all on function public.fn_registrar_encuesta_satisfaccion(uuid, boolean, text, integer, integer, integer,
  integer, integer, integer, text) from public, anon;
grant execute on function public.fn_registrar_encuesta_satisfaccion(uuid, boolean, text, integer, integer, integer,
  integer, integer, integer, text) to authenticated;
revoke all on function public.fn_informe_satisfaccion(date, date) from public, anon;
grant execute on function public.fn_informe_satisfaccion(date, date) to authenticated;
