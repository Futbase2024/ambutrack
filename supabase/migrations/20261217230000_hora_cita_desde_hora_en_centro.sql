-- "Hora en centro" del formulario de servicio = hora de CITA (decidido 17/12/2026).
--
-- En las idas, traslados.hora_programada es la hora en centro de ese día, así que la
-- cita se toma de ahí (por traslado, porque cada día puede tener su propia hora):
-- - al crear una ida sin cita: hora_cita = hora_programada;
-- - si cambia hora_programada de una ida y la cita seguía igual a ella, la cita la sigue.
-- Las vueltas no tienen cita (su hora es la recogida en el centro).
-- Sustituye a la herencia desde servicios.hora_cita de 20261217220000.

drop trigger if exists trg_servicio_propagar_hora_cita on public.servicios;
drop function if exists public.fn_servicio_propagar_hora_cita();
drop trigger if exists trg_1_heredar_hora_cita on public.traslados;
drop function if exists public.fn_traslado_heredar_hora_cita();
alter table public.servicios drop column if exists hora_cita;

create or replace function public.fn_traslado_hora_cita()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if new.tipo_traslado is distinct from 'ida' then
    return new;
  end if;
  if tg_op = 'INSERT' then
    if new.hora_cita is null then
      new.hora_cita := new.hora_programada;
    end if;
  elsif new.hora_programada is distinct from old.hora_programada
        and old.hora_cita is not distinct from old.hora_programada
        and new.hora_cita is not distinct from old.hora_cita then
    new.hora_cita := new.hora_programada;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_1_hora_cita on public.traslados;
create trigger trg_1_hora_cita
  before insert or update of hora_programada, hora_cita on public.traslados
  for each row execute function public.fn_traslado_hora_cita();

-- Idas existentes de hoy en adelante sin empezar
update public.traslados
   set hora_cita = hora_programada
 where tipo_traslado = 'ida'
   and hora_cita is null
   and hora_programada is not null
   and fecha >= current_date
   and fecha_en_origen is null;
