-- =============================================================================
-- Bucket `documentos`: cerrar lecturas entre empresas
--
-- Antes: cualquier usuario autenticado (de cualquier empresa) podía leer
-- `ausencias/`, `vacaciones/` e `historiales_medicos/`.
--
-- - ausencias/ y vacaciones/: sin uso en el código y sin ficheros; los
--   justificantes van al bucket privado `justificantes-ausencias`. Se eliminan.
-- - historiales_medicos/{personal_id}/...: el trabajador ve los suyos; admin y
--   jefe de personal gestionan solo los de trabajadores de su empresa.
-- =============================================================================

drop policy if exists "Usuarios autenticados pueden ver ausencias" on storage.objects;
drop policy if exists "Admin y jefe personal pueden subir ausencias" on storage.objects;
drop policy if exists "Admin y jefe personal pueden actualizar ausencias" on storage.objects;
drop policy if exists "Admin y jefe personal pueden eliminar ausencias" on storage.objects;
drop policy if exists "Usuarios autenticados pueden ver vacaciones" on storage.objects;
drop policy if exists "Admin y jefe personal pueden subir vacaciones" on storage.objects;
drop policy if exists "Admin y jefe personal pueden actualizar vacaciones" on storage.objects;
drop policy if exists "Admin y jefe personal pueden eliminar vacaciones" on storage.objects;

drop policy if exists "Usuarios autenticados pueden ver historiales médicos" on storage.objects;
drop policy if exists "Admin y jefe personal pueden subir historiales médicos" on storage.objects;
drop policy if exists "Admin y jefe personal pueden actualizar historiales médicos" on storage.objects;
drop policy if exists "Admin y jefe personal pueden eliminar historiales médicos" on storage.objects;

-- Gestor de personal y el trabajador pertenece a su empresa
create or replace function public.fn_gestiona_personal_de_mi_empresa(p_personal_id text)
returns boolean
language sql stable security invoker set search_path = public as $$
  select public.fn_es_gestor_personal()
     and exists (
       select 1 from public.tpersonal p
        where p.id::text = p_personal_id
          and p.empresa_id = (select public.fn_mi_empresa_id())
     );
$$;

create policy historiales_medicos_select on storage.objects
  for select to authenticated
  using (
    bucket_id = 'documentos'
    and (storage.foldername(name))[1] = 'historiales_medicos'
    and (
      (storage.foldername(name))[2] = (select public.fn_mi_personal_id())::text
      or public.fn_gestiona_personal_de_mi_empresa((storage.foldername(name))[2])
    )
  );

create policy historiales_medicos_insert on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'documentos'
    and (storage.foldername(name))[1] = 'historiales_medicos'
    and public.fn_gestiona_personal_de_mi_empresa((storage.foldername(name))[2])
  );

create policy historiales_medicos_update on storage.objects
  for update to authenticated
  using (
    bucket_id = 'documentos'
    and (storage.foldername(name))[1] = 'historiales_medicos'
    and public.fn_gestiona_personal_de_mi_empresa((storage.foldername(name))[2])
  )
  with check (
    bucket_id = 'documentos'
    and (storage.foldername(name))[1] = 'historiales_medicos'
    and public.fn_gestiona_personal_de_mi_empresa((storage.foldername(name))[2])
  );

create policy historiales_medicos_delete on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'documentos'
    and (storage.foldername(name))[1] = 'historiales_medicos'
    and public.fn_gestiona_personal_de_mi_empresa((storage.foldername(name))[2])
  );

grant execute on function public.fn_gestiona_personal_de_mi_empresa(text) to authenticated;
