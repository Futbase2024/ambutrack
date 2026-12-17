-- Tipos de notificación del taller (Fase 1) + el aviso de asignación nunca bloquea el guardado
alter table public.tnotificaciones drop constraint tnotificaciones_tipo_check;
alter table public.tnotificaciones add constraint tnotificaciones_tipo_check check (tipo = any (array[
  'vacacion_solicitada', 'vacacion_aprobada', 'vacacion_rechazada', 'ausencia_solicitada', 'ausencia_aprobada',
  'ausencia_rechazada', 'cambio_turno', 'alerta', 'info', 'traslado_asignado', 'traslado_desadjudicado',
  'traslado_iniciado', 'traslado_finalizado', 'traslado_cancelado', 'checklist_pendiente',
  'incidencia_vehiculo_reportada', 'incidencia_vehiculo_actualizada', 'inicio_turno_pendiente',
  'inicio_turno_aprobado', 'inicio_turno_rechazado', 'vestuario_solicitado', 'vestuario_aprobado',
  'vestuario_rechazado', 'vestuario_entregado', 'incidencia_traslado_reportada', 'incidencia_traslado_respuesta',
  'incidencia_traslado_actualizada', 'reposicion_solicitada', 'reposicion_resuelta', 'salida_declarada_pendiente',
  'salida_declarada_aceptada', 'salida_declarada_rechazada',
  -- Taller
  'incidencia_vehiculo_asignada', 'incidencia_vehiculo_critica', 'incidencia_vehiculo_sin_atender',
  'orden_reparacion_asignada', 'orden_reparacion_finalizada', 'orden_reparacion_esperando_repuestos',
  'orden_reparacion_reabierta'
]));

create or replace function public.fn_incidencias_efectos()
returns trigger language plpgsql security definer set search_path to 'public'
as $$
declare
  v_mat text := public.fn_taller_matricula(new.vehiculo_id);
begin
  if new.asignado_a is not null
     and (tg_op = 'INSERT' or old.asignado_a is distinct from new.asignado_a)
     and new.asignado_a is distinct from auth.uid() then
    begin
      insert into public.tnotificaciones (empresa_id, usuario_destino_id, tipo, titulo, mensaje, entidad_tipo,
                                          entidad_id, metadata, leida, created_at)
      values (new.empresa_id, new.asignado_a, 'incidencia_vehiculo_asignada',
              '🛠️ Avería asignada - ' || v_mat,
              'Se te ha asignado la avería "' || new.titulo || '" (' || v_mat || ').',
              'incidencia_vehiculo', new.id::text,
              jsonb_build_object('vehiculo_id', new.vehiculo_id, 'matricula', v_mat, 'prioridad', new.prioridad,
                                 'titulo', new.titulo, 'estado', new.estado),
              false, now());
    exception when others then
      raise warning 'fn_incidencias_efectos: no se pudo avisar de la asignación %: %', new.id, sqlerrm;
    end;
  end if;

  -- El jefe confirma la avería: sus órdenes finalizadas se cierran
  if tg_op = 'UPDATE' and new.estado is distinct from old.estado and new.estado in ('resuelta', 'cerrada') then
    perform set_config('ambutrack.taller_auto', '1', true);
    update public.tordenes_reparacion set estado = 'cerrada'
     where incidencia_id = new.id and estado = 'finalizada';
    perform set_config('ambutrack.taller_auto', '', true);
  end if;
  return null;
end;
$$;
