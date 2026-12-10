-- Vacaciones y ausencias son de personal: el jefe de tráfico deja de recibirlas.
create or replace function public.crear_notificacion_jefes_personal(
  p_tipo text, p_titulo text, p_mensaje text,
  p_entidad_tipo text default null, p_entidad_id text default null,
  p_metadata jsonb default '{}'::jsonb)
returns void
language plpgsql security definer
set search_path to 'public'
as $$
declare
  v_jefe record;
  v_empresa_id uuid := public.fn_mi_empresa_id();
begin
  if v_empresa_id is null then
    return;
  end if;
  for v_jefe in
    select u.id
      from public.usuarios u
     where u.activo = true
       and u.rol in ('admin', 'jefe_personal')
       and u.empresa_id = v_empresa_id
       and u.id <> coalesce(auth.uid(), '00000000-0000-0000-0000-000000000000'::uuid)
  loop
    insert into public.tnotificaciones (
      empresa_id, usuario_destino_id, tipo, titulo, mensaje, entidad_tipo, entidad_id,
      leida, fecha_lectura, metadata, created_at, updated_at
    ) values (
      v_empresa_id, v_jefe.id, p_tipo, p_titulo, p_mensaje, p_entidad_tipo, p_entidad_id,
      false, null, p_metadata, now(), now()
    );
  end loop;
end;
$$;
