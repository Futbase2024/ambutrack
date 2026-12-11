-- documentos/documentacion_vehiculos/{vehiculo_id}/...: además del rol, el vehículo
-- debe ser de la empresa del usuario (antes bastaba el rol para leer cualquier empresa)

create or replace function public.fn_vehiculo_de_mi_empresa(p_vehiculo_id text)
returns boolean language sql stable set search_path to 'public' as $$
  select exists (
    select 1 from public.tvehiculos v
     where v.id::text = p_vehiculo_id
       and v.empresa_id = (select public.fn_mi_empresa_id())
  );
$$;

drop policy if exists documentos_vehiculos_select on storage.objects;
drop policy if exists documentos_vehiculos_insert on storage.objects;
drop policy if exists documentos_vehiculos_update on storage.objects;
drop policy if exists documentos_vehiculos_delete on storage.objects;

create policy documentos_vehiculos_select on storage.objects for select to authenticated
  using (bucket_id = 'documentos' and (storage.foldername(name))[1] = 'documentacion_vehiculos'
         and public.fn_rol_en(array['admin','jefe_trafico','jefe_mantenimiento','tecnico','administrativo'])
         and public.fn_vehiculo_de_mi_empresa((storage.foldername(name))[2]));
create policy documentos_vehiculos_insert on storage.objects for insert to authenticated
  with check (bucket_id = 'documentos' and (storage.foldername(name))[1] = 'documentacion_vehiculos'
         and public.fn_rol_en(array['admin','jefe_trafico','jefe_mantenimiento','tecnico','administrativo'])
         and public.fn_vehiculo_de_mi_empresa((storage.foldername(name))[2]));
create policy documentos_vehiculos_update on storage.objects for update to authenticated
  using (bucket_id = 'documentos' and (storage.foldername(name))[1] = 'documentacion_vehiculos'
         and public.fn_rol_en(array['admin','jefe_trafico','jefe_mantenimiento','tecnico','administrativo'])
         and public.fn_vehiculo_de_mi_empresa((storage.foldername(name))[2]));
create policy documentos_vehiculos_delete on storage.objects for delete to authenticated
  using (bucket_id = 'documentos' and (storage.foldername(name))[1] = 'documentacion_vehiculos'
         and public.fn_rol_en(array['admin','jefe_mantenimiento','administrativo'])
         and public.fn_vehiculo_de_mi_empresa((storage.foldername(name))[2]));
