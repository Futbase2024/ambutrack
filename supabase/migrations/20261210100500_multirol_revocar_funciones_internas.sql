-- Multirol: las funciones que consultan roles de OTRO usuario solo se usan dentro de
-- funciones security definer; los clientes solo necesitan fn_mis_roles / fn_rol_en.
revoke execute on function public.fn_usuario_roles(uuid) from authenticated;
revoke execute on function public.fn_usuario_tiene_rol(uuid, text[]) from authenticated;
