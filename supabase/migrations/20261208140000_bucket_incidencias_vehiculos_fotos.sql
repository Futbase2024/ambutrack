-- Fotos de averías reportadas desde el móvil (máximo 3 por avería).
-- Bucket privado; ruta: {empresa_id}/{incidencia_id}/{archivo}
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('incidencias-vehiculos', 'incidencias-vehiculos', false, 5242880, array['image/jpeg','image/png','image/heic','image/webp'])
on conflict (id) do nothing;

create policy incidencias_vehiculos_fotos_select on storage.objects for select to authenticated
  using (bucket_id = 'incidencias-vehiculos' and (storage.foldername(name))[1] = (select fn_mi_empresa_id())::text);

create policy incidencias_vehiculos_fotos_insert on storage.objects for insert to authenticated
  with check (bucket_id = 'incidencias-vehiculos' and (storage.foldername(name))[1] = (select fn_mi_empresa_id())::text);

create policy incidencias_vehiculos_fotos_delete on storage.objects for delete to authenticated
  using (bucket_id = 'incidencias-vehiculos'
         and (storage.foldername(name))[1] = (select fn_mi_empresa_id())::text
         and (select fn_rol_actual()) = any (array['admin','jefe_mantenimiento']));
