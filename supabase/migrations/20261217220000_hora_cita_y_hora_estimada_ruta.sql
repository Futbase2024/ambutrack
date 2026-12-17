-- Hora de cita en destino y hora estimada de recogida de la ruta compartida
-- (la herencia de la cita se sustituye en 20261217230000: la cita sale de la hora en centro)
--
-- - servicios.hora_cita: hora a la que el paciente debe estar en el destino (solo ida).
--   hora_recogida / traslados.hora_programada siguen siendo la hora de RECOGIDA.
-- - traslados.hora_cita: heredada del servicio en los traslados de ida (al crearlos
--   y al editar el servicio, mientras no hayan empezado).
-- - traslados.ruta_hora_estimada: hora estimada de recogida calculada al aceptar
--   una ruta compartida (null = sin ruta).

alter table public.servicios
  add column if not exists hora_cita time;
comment on column public.servicios.hora_cita is
  'Hora de cita en destino (ida). Opcional; la hora de recogida es hora_recogida';

alter table public.traslados
  add column if not exists hora_cita time,
  add column if not exists ruta_hora_estimada time;
comment on column public.traslados.hora_cita is
  'Hora de cita en destino (solo ida, heredada del servicio). hora_programada es la recogida';
comment on column public.traslados.ruta_hora_estimada is
  'Hora estimada de recogida en la ruta compartida aceptada por coordinación (null = sin ruta)';

-- Al crear un traslado de ida, hereda la cita del servicio
create or replace function public.fn_traslado_heredar_hora_cita()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if new.hora_cita is null and new.tipo_traslado = 'ida' and new.id_servicio is not null then
    select s.hora_cita into new.hora_cita from servicios s where s.id = new.id_servicio;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_1_heredar_hora_cita on public.traslados;
create trigger trg_1_heredar_hora_cita
  before insert on public.traslados
  for each row execute function public.fn_traslado_heredar_hora_cita();

-- Al cambiar la cita del servicio, se propaga a sus idas de hoy en adelante sin empezar
create or replace function public.fn_servicio_propagar_hora_cita()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if new.hora_cita is distinct from old.hora_cita then
    update traslados t
       set hora_cita = new.hora_cita
     where t.id_servicio = new.id
       and t.tipo_traslado = 'ida'
       and t.fecha >= current_date
       and t.fecha_en_origen is null
       and coalesce(t.estado, 'pendiente') in ('pendiente', 'asignado', 'enviado', 'recibido_conductor');
  end if;
  return new;
end;
$$;

drop trigger if exists trg_servicio_propagar_hora_cita on public.servicios;
create trigger trg_servicio_propagar_hora_cita
  after update of hora_cita on public.servicios
  for each row execute function public.fn_servicio_propagar_hora_cita();

-- Guardar ruta: ahora también la hora estimada de recogida ("hora": "HH:MM", opcional)
create or replace function public.fn_guardar_ruta_compartida(
  p_paradas jsonb,
  p_quitar uuid[] default '{}'
)
returns integer
language plpgsql
security invoker
set search_path = public
as $$
declare
  v_filas integer := 0;
begin
  update traslados
     set ruta_orden_recogida = null,
         ruta_orden_entrega = null,
         ruta_hora_estimada = null
   where id = any(p_quitar);

  update traslados t
     set ruta_orden_recogida = (p->>'recogida')::smallint,
         ruta_orden_entrega = (p->>'entrega')::smallint,
         ruta_hora_estimada = nullif(p->>'hora', '')::time
    from jsonb_array_elements(p_paradas) p
   where t.id = (p->>'id')::uuid;
  get diagnostics v_filas = row_count;

  if v_filas <> jsonb_array_length(p_paradas) then
    raise exception 'Solo se han podido actualizar % de % traslados', v_filas, jsonb_array_length(p_paradas);
  end if;
  return v_filas;
end;
$$;

revoke execute on function public.fn_guardar_ruta_compartida(jsonb, uuid[]) from public, anon;
grant execute on function public.fn_guardar_ruta_compartida(jsonb, uuid[]) to authenticated;
