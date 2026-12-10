-- crear_notificacion_gestores_flota es SECURITY DEFINER y acepta p_empresa_id:
-- cualquier usuario autenticado podía crear notificaciones para los gestores de
-- cualquier empresa. Ya no se llama desde las apps (se quitó el 19/11/2026);
-- solo la usan funciones SECURITY DEFINER, que se ejecutan como propietario.
revoke all on function public.crear_notificacion_gestores_flota(text, text, text, text, text, jsonb, uuid, uuid)
  from public, anon, authenticated;
grant execute on function public.crear_notificacion_gestores_flota(text, text, text, text, text, jsonb, uuid, uuid)
  to service_role;
