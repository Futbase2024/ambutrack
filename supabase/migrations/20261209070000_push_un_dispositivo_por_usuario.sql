-- =====================================================
-- Push: un solo móvil activo por usuario
-- Al registrar (o reafirmar al volver a primer plano) el token de un móvil,
-- se dan de baja los demás tokens del mismo usuario. Solo recibe push el
-- último móvil en el que se abrió la app con sesión iniciada.
-- =====================================================

create or replace function public.fn_registrar_dispositivo_push(
  p_token text,
  p_plataforma text,
  p_app_version text default null
)
returns void
language plpgsql
security definer
set search_path to 'public'
as $function$
begin
  if auth.uid() is null then
    raise exception 'Sesión no válida' using errcode = '42501';
  end if;
  if p_token is null or length(p_token) < 20 or p_plataforma not in ('android', 'ios') then
    raise exception 'Datos de dispositivo no válidos' using errcode = '22023';
  end if;

  -- Un usuario = un móvil: los demás dispositivos del usuario dejan de recibir push
  delete from dispositivos_push
  where usuario_id = auth.uid()
    and token <> p_token;

  insert into dispositivos_push (usuario_id, token, plataforma, app_version)
  values (auth.uid(), p_token, p_plataforma, p_app_version)
  on conflict (token) do update
    set usuario_id = excluded.usuario_id,
        plataforma = excluded.plataforma,
        app_version = excluded.app_version,
        updated_at = now();
end;
$function$;
