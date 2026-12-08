-- =============================================================================
-- Bucket privado para justificantes de ausencias subidos desde la app móvil
--
-- Ruta: {empresa_id}/{personal_id}/{ausencia_id}/{archivo}
-- - El trabajador sube y ve los suyos.
-- - Quien puede ver personal (fn_puede_ver_personal) ve los de su empresa.
-- - Solo gestores de personal borran.
-- La ruta se guarda en ausencias.documento_storage_path.
-- =============================================================================

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'justificantes-ausencias', 'justificantes-ausencias', false, 10485760,
  array['application/pdf', 'image/jpeg', 'image/png', 'image/heic', 'image/webp']
)
on conflict (id) do nothing;

create policy justificantes_ausencias_insert on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'justificantes-ausencias'
    and (storage.foldername(name))[1] = (select public.fn_mi_empresa_id())::text
    and (storage.foldername(name))[2] = (select public.fn_mi_personal_id())::text
  );

create policy justificantes_ausencias_select on storage.objects
  for select to authenticated
  using (
    bucket_id = 'justificantes-ausencias'
    and (storage.foldername(name))[1] = (select public.fn_mi_empresa_id())::text
    and (
      (storage.foldername(name))[2] = (select public.fn_mi_personal_id())::text
      or (select public.fn_puede_ver_personal())
    )
  );

create policy justificantes_ausencias_delete on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'justificantes-ausencias'
    and (storage.foldername(name))[1] = (select public.fn_mi_empresa_id())::text
    and (select public.fn_es_gestor_personal())
  );
