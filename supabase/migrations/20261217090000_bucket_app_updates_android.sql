-- Bucket público para la autoactualización de la app Android (APK + version.json).
-- Lectura pública por URL /object/public (sin política SELECT: no permite listar).
-- La escritura solo con la service_role (script apps/mobile/scripts/publicar_android.sh).
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'app-updates', 'app-updates', true, 314572800,
  array['application/vnd.android.package-archive', 'application/json', 'application/octet-stream']
)
on conflict (id) do update
  set public = excluded.public,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;
