-- El trabajador puede anular sus solicitudes pendientes (vacaciones y ausencias)
-- La fila antigua debe estar 'pendiente' (USING); la nueva puede quedar 'pendiente' o 'cancelada'.

alter policy vacaciones_update on public.vacaciones
  with check (
    fn_es_gestor_personal()
    or ((id_personal)::text = (fn_mi_personal_id())::text and lower(estado) in ('pendiente', 'cancelada'))
  );

alter policy ausencias_update on public.ausencias
  with check (
    fn_es_gestor_personal()
    or ((id_personal)::text = (fn_mi_personal_id())::text and lower((estado)::text) in ('pendiente', 'cancelada'))
  );

-- Aviso a coordinación (misma empresa) cuando el propio trabajador anula una solicitud pendiente
create or replace function public.fn_notificar_tramite_anulado()
returns trigger
language plpgsql
security definer
set search_path to 'public', 'extensions'
as $function$
declare
  v_jefe record;
  v_nombre text;
  v_es_vac boolean := tg_table_name = 'vacaciones';
begin
  if lower(old.estado::text) <> 'pendiente'
     or lower(new.estado::text) <> 'cancelada'
     or (new.id_personal)::text is distinct from (public.fn_mi_personal_id())::text then
    return new;
  end if;

  select trim(nombre || ' ' || coalesce(apellidos, '')) into v_nombre from public.tpersonal where id = new.id_personal;

  for v_jefe in
    select usuario_id from public.tpersonal
     where categoria in ('admin', 'jefe_personal', 'jefe_trafico')
       and activo
       and empresa_id = new.empresa_id
       and usuario_id is not null
  loop
    perform public.crear_notificacion(
      v_jefe.usuario_id,
      'info',
      case when v_es_vac then 'Vacaciones anuladas' else 'Ausencia anulada' end,
      coalesce(v_nombre, 'Un trabajador') || ' ha anulado su solicitud de '
        || case when v_es_vac then 'vacaciones' else 'ausencia' end || ' ('
        || to_char(new.fecha_inicio::date, 'DD/MM/YYYY') || ' - ' || to_char(new.fecha_fin::date, 'DD/MM/YYYY') || ')',
      case when v_es_vac then 'vacacion' else 'ausencia' end,
      new.id::text,
      jsonb_build_object(
        'personal_nombre', v_nombre,
        'fecha_inicio', new.fecha_inicio::date,
        'fecha_fin', new.fecha_fin::date,
        'anulada', true
      )
    );
  end loop;

  return new;
end;
$function$;

drop trigger if exists trg_notificar_vacacion_anulada on public.vacaciones;
create trigger trg_notificar_vacacion_anulada
  after update of estado on public.vacaciones
  for each row execute function public.fn_notificar_tramite_anulado();

drop trigger if exists trg_notificar_ausencia_anulada on public.ausencias;
create trigger trg_notificar_ausencia_anulada
  after update of estado on public.ausencias
  for each row execute function public.fn_notificar_tramite_anulado();
