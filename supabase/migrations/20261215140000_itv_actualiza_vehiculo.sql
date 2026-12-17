-- =====================================================
-- ITV favorable → actualiza la última y la próxima ITV del vehículo
--
-- Al registrar una ITV favorable en titv_revisiones:
--  · si no trae fecha de vencimiento, se calcula con la periodicidad de las
--    ambulancias (RD 920/2017): anual hasta 5 años desde la primera
--    matriculación y semestral después (intervalo_meses manda si viene);
--  · tvehiculos.ultima_itv / proxima_itv pasan a ser los de esta ITV, salvo
--    que el vehículo ya tenga apuntada una ITV posterior.
-- =====================================================

create or replace function public.fn_itv_actualizar_vehiculo()
returns trigger
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_matriculacion date;
  v_meses integer;
begin
  if new.tipo <> 'itv' or new.resultado <> 'favorable' then
    return new;
  end if;

  select fecha_primera_matriculacion into v_matriculacion
    from public.tvehiculos
   where id = new.vehiculo_id and empresa_id = new.empresa_id;

  if new.fecha_vencimiento is null then
    v_meses := coalesce(
      new.intervalo_meses,
      case when v_matriculacion is not null and new.fecha >= (v_matriculacion + interval '5 years')::date
           then 6 else 12 end
    );
    new.fecha_vencimiento := (new.fecha + make_interval(months => v_meses))::timestamptz;
  end if;

  update public.tvehiculos
     set ultima_itv = new.fecha,
         proxima_itv = new.fecha_vencimiento::date
   where id = new.vehiculo_id
     and empresa_id = new.empresa_id
     and (ultima_itv is null or ultima_itv <= new.fecha);

  return new;
end;
$$;

drop trigger if exists trg_titv_vehiculo_itv on public.titv_revisiones;
create trigger trg_titv_vehiculo_itv
  before insert or update of tipo, resultado, fecha, fecha_vencimiento, intervalo_meses
  on public.titv_revisiones
  for each row execute function public.fn_itv_actualizar_vehiculo();
