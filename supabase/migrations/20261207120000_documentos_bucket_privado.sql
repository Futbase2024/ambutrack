-- =====================================================================
-- Bucket `documentos` privado (multiempresa, cierre de Fase 4 Storage)
-- =====================================================================
-- La web ya abre los documentos con URL firmada (core/utils/storage_documento.dart),
-- desplegada el 07/12/2026. El móvil no usa este bucket.
--
-- Además, la carpeta `documentacion_vehiculos/` no tenía políticas en Storage:
-- con el bucket público se podía leer por URL, pero subir fallaba (sin INSERT)
-- y con el bucket privado tampoco se podría firmar la URL (sin SELECT).
-- Se usan los mismos roles que la tabla ambutrack_documentacion_vehiculos.
-- La separación por empresa la sigue haciendo la política restrictiva
-- p_empresa_storage (dueño del fichero = empresa del usuario).
-- =====================================================================

drop policy if exists documentos_vehiculos_select on storage.objects;
drop policy if exists documentos_vehiculos_insert on storage.objects;
drop policy if exists documentos_vehiculos_update on storage.objects;
drop policy if exists documentos_vehiculos_delete on storage.objects;

create policy documentos_vehiculos_select on storage.objects for select to authenticated
  using (
    bucket_id = 'documentos'
    and (storage.foldername(name))[1] = 'documentacion_vehiculos'
    and public.fn_rol_en(array['admin', 'jefe_trafico', 'jefe_mantenimiento', 'tecnico', 'administrativo'])
  );

create policy documentos_vehiculos_insert on storage.objects for insert to authenticated
  with check (
    bucket_id = 'documentos'
    and (storage.foldername(name))[1] = 'documentacion_vehiculos'
    and public.fn_rol_en(array['admin', 'jefe_trafico', 'jefe_mantenimiento', 'tecnico', 'administrativo'])
  );

create policy documentos_vehiculos_update on storage.objects for update to authenticated
  using (
    bucket_id = 'documentos'
    and (storage.foldername(name))[1] = 'documentacion_vehiculos'
    and public.fn_rol_en(array['admin', 'jefe_trafico', 'jefe_mantenimiento', 'tecnico', 'administrativo'])
  );

create policy documentos_vehiculos_delete on storage.objects for delete to authenticated
  using (
    bucket_id = 'documentos'
    and (storage.foldername(name))[1] = 'documentacion_vehiculos'
    and public.fn_rol_en(array['admin', 'jefe_mantenimiento', 'administrativo'])
  );

update storage.buckets set public = false where id = 'documentos';
