-- =====================================================
-- MULTIEMPRESA · Fase 4 (Storage)
-- Cada fichero pertenece a la empresa de quien lo subió (storage.objects.owner).
-- El bucket `documentos` se hace privado en una migración posterior, cuando la web
-- ya abra los documentos con URL firmada (ver docs/plans/multiempresa.md).
-- =====================================================

create or replace function public.fn_empresa_de_usuario(p_usuario uuid)
returns uuid
language sql stable security definer
set search_path to 'public'
as $$
  select empresa_id from public.usuarios where id = p_usuario
$$;
revoke all on function public.fn_empresa_de_usuario(uuid) from public, anon;
grant execute on function public.fn_empresa_de_usuario(uuid) to authenticated;

-- Ficheros privados: solo los de tu empresa (los logos son públicos por diseño)
drop policy if exists p_empresa_storage on storage.objects;
create policy p_empresa_storage on storage.objects as restrictive for all to authenticated
  using (
    bucket_id = 'empresas-logos'
    or owner is null
    or public.fn_empresa_de_usuario(owner) = (select public.fn_mi_empresa_id())
  )
  with check (
    bucket_id = 'empresas-logos'
    or public.fn_empresa_de_usuario(coalesce(owner, auth.uid())) = (select public.fn_mi_empresa_id())
  );

-- Logos: cada empresa solo escribe en su carpeta (<empresa_id>/...)
drop policy if exists p_logos_insert on storage.objects;
drop policy if exists p_logos_update on storage.objects;
drop policy if exists p_logos_delete on storage.objects;
create policy p_logos_insert on storage.objects as restrictive for insert to authenticated
  with check (bucket_id <> 'empresas-logos'
              or (storage.foldername(name))[1] = (select public.fn_mi_empresa_id())::text
              or (select public.fn_es_superadmin()));
create policy p_logos_update on storage.objects as restrictive for update to authenticated
  using (bucket_id <> 'empresas-logos'
         or (storage.foldername(name))[1] = (select public.fn_mi_empresa_id())::text
         or (select public.fn_es_superadmin()));
create policy p_logos_delete on storage.objects as restrictive for delete to authenticated
  using (bucket_id <> 'empresas-logos'
         or (storage.foldername(name))[1] = (select public.fn_mi_empresa_id())::text
         or (select public.fn_es_superadmin()));
