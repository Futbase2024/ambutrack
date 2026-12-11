-- Subida de archivos en ITV/revisiones y en documentación de personal (bucket privado 'documentos')

-- ITV/revisiones: documentos/itv/{empresa_id}/{vehiculo_id}/...
create policy itv_documentos_select on storage.objects for select to authenticated
  using (bucket_id = 'documentos' and (storage.foldername(name))[1] = 'itv'
         and (storage.foldername(name))[2] = (select public.fn_mi_empresa_id())::text);
create policy itv_documentos_insert on storage.objects for insert to authenticated
  with check (bucket_id = 'documentos' and (storage.foldername(name))[1] = 'itv'
         and (storage.foldername(name))[2] = (select public.fn_mi_empresa_id())::text);
create policy itv_documentos_update on storage.objects for update to authenticated
  using (bucket_id = 'documentos' and (storage.foldername(name))[1] = 'itv'
         and (storage.foldername(name))[2] = (select public.fn_mi_empresa_id())::text);
create policy itv_documentos_delete on storage.objects for delete to authenticated
  using (bucket_id = 'documentos' and (storage.foldername(name))[1] = 'itv'
         and (storage.foldername(name))[2] = (select public.fn_mi_empresa_id())::text);

-- Documentación de personal: documentos/documentacion_personal/{personal_id}/...
create or replace function public.fn_personal_de_mi_empresa(p_personal_id text)
returns boolean language sql stable set search_path to 'public' as $$
  select exists (
    select 1 from public.tpersonal p
     where p.id::text = p_personal_id
       and p.empresa_id = (select public.fn_mi_empresa_id())
  );
$$;

create policy documentacion_personal_select on storage.objects for select to authenticated
  using (bucket_id = 'documentos' and (storage.foldername(name))[1] = 'documentacion_personal'
         and ((storage.foldername(name))[2] = (select public.fn_mi_personal_id())::text
              or (public.fn_puede_ver_personal()
                  and public.fn_personal_de_mi_empresa((storage.foldername(name))[2]))));
create policy documentacion_personal_insert on storage.objects for insert to authenticated
  with check (bucket_id = 'documentos' and (storage.foldername(name))[1] = 'documentacion_personal'
         and public.fn_rol_en(array['admin','jefe_personal'])
         and public.fn_personal_de_mi_empresa((storage.foldername(name))[2]));
create policy documentacion_personal_update on storage.objects for update to authenticated
  using (bucket_id = 'documentos' and (storage.foldername(name))[1] = 'documentacion_personal'
         and public.fn_rol_en(array['admin','jefe_personal'])
         and public.fn_personal_de_mi_empresa((storage.foldername(name))[2]));
create policy documentacion_personal_delete on storage.objects for delete to authenticated
  using (bucket_id = 'documentos' and (storage.foldername(name))[1] = 'documentacion_personal'
         and public.fn_rol_en(array['admin','jefe_personal'])
         and public.fn_personal_de_mi_empresa((storage.foldername(name))[2]));
