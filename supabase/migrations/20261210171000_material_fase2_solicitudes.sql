-- =====================================================================================
-- Material y caducidades · Fase 2 · T2: solicitudes de reposición (D2-A)
-- Técnico pide (móvil) → bandeja de jefe de mantenimiento (móvil y web) → servir (FEFO) o rechazar.
-- Requiere 20261210170000_material_fase2_lotes.sql
-- =====================================================================================

-- Nuevos tipos de notificación
alter table public.tnotificaciones drop constraint if exists tnotificaciones_tipo_check;
alter table public.tnotificaciones add constraint tnotificaciones_tipo_check check (tipo = any (array[
  'vacacion_solicitada', 'vacacion_aprobada', 'vacacion_rechazada', 'ausencia_solicitada', 'ausencia_aprobada',
  'ausencia_rechazada', 'cambio_turno', 'alerta', 'info', 'traslado_asignado', 'traslado_desadjudicado',
  'traslado_iniciado', 'traslado_finalizado', 'traslado_cancelado', 'checklist_pendiente',
  'incidencia_vehiculo_reportada', 'incidencia_vehiculo_actualizada', 'inicio_turno_pendiente',
  'inicio_turno_aprobado', 'inicio_turno_rechazado', 'vestuario_solicitado', 'vestuario_aprobado',
  'vestuario_rechazado', 'vestuario_entregado', 'incidencia_traslado_reportada', 'incidencia_traslado_respuesta',
  'incidencia_traslado_actualizada', 'reposicion_solicitada', 'reposicion_resuelta'
]::text[]));

-- -------------------------------------------------------------------------------------
-- Tabla
-- -------------------------------------------------------------------------------------
create table if not exists public.solicitudes_reposicion (
  id                uuid primary key default gen_random_uuid(),
  empresa_id        uuid not null,
  vehiculo_id       uuid not null references public.tvehiculos(id) on delete cascade,
  producto_id       uuid not null references public.productos(id) on delete cascade,
  stock_vehiculo_id uuid references public.stock_vehiculo(id) on delete set null,
  lote_vehiculo_id  uuid references public.stock_vehiculo_lotes(id) on delete set null,
  cantidad          integer not null check (cantidad > 0),
  causa             text not null default 'falta' check (causa in ('caducidad', 'falta', 'deterioro', 'otro')),
  observaciones     text,
  estado            text not null default 'pendiente'
                    check (estado in ('pendiente', 'servida', 'rechazada', 'anulada')),
  solicitado_por    uuid not null default auth.uid(),
  resuelto_por      uuid,
  resuelta_at       timestamptz,
  motivo_rechazo    text,
  movimiento_id     uuid references public.movimientos_stock(id) on delete set null,
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now()
);

-- Una sola solicitud pendiente por vehículo y producto
create unique index if not exists solicitudes_reposicion_pendiente_uk
  on public.solicitudes_reposicion (vehiculo_id, producto_id) where estado = 'pendiente';
create index if not exists solicitudes_reposicion_empresa_estado_idx
  on public.solicitudes_reposicion (empresa_id, estado, created_at desc);
create index if not exists solicitudes_reposicion_solicitante_idx
  on public.solicitudes_reposicion (solicitado_por, created_at desc);

create trigger trg_00_empresa before insert on public.solicitudes_reposicion
  for each row execute function public.fn_set_empresa_id('tvehiculos', 'vehiculo_id');

alter table public.solicitudes_reposicion enable row level security;

create policy p_empresa on public.solicitudes_reposicion as restrictive for all
  using (empresa_id = (select public.fn_mi_empresa_id()))
  with check (empresa_id = (select public.fn_mi_empresa_id()));

-- Lectura: quien la pidió o personal de almacén. Escrituras solo por RPC.
create policy solicitudes_reposicion_select on public.solicitudes_reposicion
  for select to authenticated
  using (solicitado_por = (select auth.uid())
         or public.fn_rol_en(array['admin', 'jefe_mantenimiento', 'tecnico']));

-- -------------------------------------------------------------------------------------
-- Funciones
-- -------------------------------------------------------------------------------------

-- Texto "PRODUCTO · MATRÍCULA" para los avisos
create or replace function public.fn_sr_descripcion(p_id uuid)
returns text
language sql
stable
security definer
set search_path to 'public'
as $$
  select upper(p.nombre) || ' · ' || v.matricula || ' · ' || s.cantidad || ' ud.'
    from solicitudes_reposicion s
    join productos p on p.id = s.producto_id
    join tvehiculos v on v.id = s.vehiculo_id
   where s.id = p_id;
$$;

-- Aviso al solicitante cuando se resuelve
create or replace function public.fn_sr_avisar_solicitante(p_id uuid, p_titulo text, p_mensaje text)
returns void
language plpgsql
security definer
set search_path to 'public'
as $$
begin
  insert into tnotificaciones (empresa_id, usuario_destino_id, tipo, titulo, mensaje, entidad_tipo, entidad_id,
                               metadata)
  select s.empresa_id, s.solicitado_por, 'reposicion_resuelta', p_titulo, p_mensaje, 'solicitud_reposicion',
         s.id::text, jsonb_build_object('estado', s.estado, 'vehiculo_id', s.vehiculo_id)
    from solicitudes_reposicion s
   where s.id = p_id and s.solicitado_por is distinct from auth.uid();
end;
$$;

revoke all on function public.fn_sr_descripcion(uuid) from public, anon, authenticated;
revoke all on function public.fn_sr_avisar_solicitante(uuid, text, text) from public, anon, authenticated;

-- Pedir reposición (cualquier usuario con rol en la empresa)
create or replace function public.fn_solicitar_reposicion(
  p_vehiculo_id uuid,
  p_producto_id uuid,
  p_cantidad integer,
  p_causa text default 'falta',
  p_observaciones text default null,
  p_lote_vehiculo_id uuid default null
)
returns uuid
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_id uuid;
  v_sv uuid;
begin
  perform fn_exigir_misma_empresa('tvehiculos', p_vehiculo_id);
  perform fn_exigir_misma_empresa('stock_vehiculo_lotes', p_lote_vehiculo_id);
  if auth.uid() is null or fn_rol_actual() is null then
    raise exception 'Permiso denegado' using errcode = '42501';
  end if;
  if p_cantidad is null or p_cantidad <= 0 then
    raise exception 'Cantidad no válida: %', p_cantidad using errcode = '22023';
  end if;

  if p_lote_vehiculo_id is not null then
    select l.stock_vehiculo_id into v_sv
      from stock_vehiculo_lotes l
      join stock_vehiculo sv on sv.id = l.stock_vehiculo_id
     where l.id = p_lote_vehiculo_id and sv.vehiculo_id = p_vehiculo_id and sv.producto_id = p_producto_id;
    if v_sv is null then
      raise exception 'El lote no corresponde a ese vehículo y producto' using errcode = '22023';
    end if;
  else
    select id into v_sv from stock_vehiculo
     where vehiculo_id = p_vehiculo_id and producto_id = p_producto_id
     order by excluido, (plantilla_item_id is null), id
     limit 1;
  end if;

  begin
    insert into solicitudes_reposicion (vehiculo_id, producto_id, stock_vehiculo_id, lote_vehiculo_id, cantidad, causa,
                                        observaciones)
    values (p_vehiculo_id, p_producto_id, v_sv, p_lote_vehiculo_id, p_cantidad, coalesce(p_causa, 'falta'),
            nullif(btrim(p_observaciones), ''))
    returning id into v_id;
  exception when unique_violation then
    raise exception 'Ya hay una solicitud pendiente de este material para el vehículo' using errcode = '23505';
  end;

  perform crear_notificacion_gestores_flota(
    'reposicion_solicitada',
    'Solicitud de reposición',
    fn_sr_descripcion(v_id),
    'solicitud_reposicion',
    v_id::text,
    jsonb_build_object('vehiculo_id', p_vehiculo_id, 'producto_id', p_producto_id, 'causa', p_causa),
    auth.uid()
  );
  return v_id;
end;
$$;

-- Servir: transferencia FEFO desde el almacén (y baja del lote caducado si se indica)
create or replace function public.fn_servir_reposicion(
  p_id uuid,
  p_stock_id uuid,
  p_cantidad integer default null,
  p_motivo_no_fefo text default null,
  p_retirar_caducado boolean default true
)
returns json
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_sol      solicitudes_reposicion%rowtype;
  v_producto uuid;
  v_lote     stock_vehiculo_lotes%rowtype;
  v_baja     uuid;
  v_entrada  json;
begin
  perform fn_sv_exigir_almacen();
  perform fn_exigir_misma_empresa('solicitudes_reposicion', p_id);

  select * into v_sol from solicitudes_reposicion where id = p_id for update;
  if not found then
    raise exception 'Solicitud no encontrada' using errcode = 'P0002';
  end if;
  if v_sol.estado <> 'pendiente' then
    raise exception 'La solicitud ya está %', v_sol.estado using errcode = '22023';
  end if;
  select id_producto into v_producto from stock where id = p_stock_id;
  if v_producto is distinct from v_sol.producto_id then
    raise exception 'El lote del almacén es de otro producto' using errcode = '22023';
  end if;

  if p_retirar_caducado and v_sol.lote_vehiculo_id is not null then
    select * into v_lote from stock_vehiculo_lotes where id = v_sol.lote_vehiculo_id;
    if found and v_lote.cantidad > 0 and v_lote.fecha_caducidad < current_date then
      v_baja := fn_sv_baja_interna(v_lote.id, null,
                                   'Reposición: retirada del lote ' || coalesce(v_lote.lote, '(sin lote)'));
    end if;
  end if;

  v_entrada := fn_sv_transferir_interno(p_stock_id, v_sol.vehiculo_id, coalesce(p_cantidad, v_sol.cantidad),
                                        'Solicitud de reposición', p_motivo_no_fefo, true);

  update solicitudes_reposicion
     set estado = 'servida', resuelto_por = auth.uid(), resuelta_at = now(), updated_at = now(),
         movimiento_id = (v_entrada ->> 'movimiento_id')::uuid,
         stock_vehiculo_id = (v_entrada ->> 'stock_vehiculo_id')::uuid
   where id = p_id;

  perform fn_sr_avisar_solicitante(p_id, 'Reposición servida', fn_sr_descripcion(p_id));
  return json_build_object('success', true, 'baja_movimiento_id', v_baja, 'entrada', v_entrada);
end;
$$;

-- Rechazar con motivo
create or replace function public.fn_rechazar_reposicion(p_id uuid, p_motivo text)
returns void
language plpgsql
security definer
set search_path to 'public'
as $$
begin
  perform fn_sv_exigir_almacen();
  perform fn_exigir_misma_empresa('solicitudes_reposicion', p_id);
  if nullif(btrim(p_motivo), '') is null then
    raise exception 'Indica el motivo del rechazo' using errcode = '22023';
  end if;
  update solicitudes_reposicion
     set estado = 'rechazada', motivo_rechazo = btrim(p_motivo), resuelto_por = auth.uid(), resuelta_at = now(),
         updated_at = now()
   where id = p_id and estado = 'pendiente';
  if not found then
    raise exception 'La solicitud no existe o ya está resuelta' using errcode = '22023';
  end if;
  perform fn_sr_avisar_solicitante(p_id, 'Reposición rechazada', fn_sr_descripcion(p_id) || ' · ' || btrim(p_motivo));
end;
$$;

-- Anular (solo quien la pidió o admin, mientras siga pendiente)
create or replace function public.fn_anular_reposicion(p_id uuid)
returns void
language plpgsql
security definer
set search_path to 'public'
as $$
begin
  perform fn_exigir_misma_empresa('solicitudes_reposicion', p_id);
  update solicitudes_reposicion
     set estado = 'anulada', resuelto_por = auth.uid(), resuelta_at = now(), updated_at = now()
   where id = p_id
     and estado = 'pendiente'
     and (solicitado_por = auth.uid() or coalesce(fn_rol_en(array['admin']), false));
  if not found then
    raise exception 'No puedes anular esta solicitud' using errcode = '42501';
  end if;
end;
$$;

revoke all on function public.fn_solicitar_reposicion(uuid, uuid, integer, text, text, uuid) from public, anon;
revoke all on function public.fn_servir_reposicion(uuid, uuid, integer, text, boolean) from public, anon;
revoke all on function public.fn_rechazar_reposicion(uuid, text) from public, anon;
revoke all on function public.fn_anular_reposicion(uuid) from public, anon;

grant execute on function public.fn_solicitar_reposicion(uuid, uuid, integer, text, text, uuid) to authenticated;
grant execute on function public.fn_servir_reposicion(uuid, uuid, integer, text, boolean) to authenticated;
grant execute on function public.fn_rechazar_reposicion(uuid, text) to authenticated;
grant execute on function public.fn_anular_reposicion(uuid) to authenticated;
