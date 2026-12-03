-- =============================================
-- FIX de la 075: fn_sincronizar_taller_id se ejecutaba como el usuario que
-- guarda (SECURITY INVOKER) y llama a fn_resolver_taller_id, cuyo EXECUTE se
-- había retirado a authenticated → guardar un mantenimiento, ITV o avería
-- desde la app daba "permission denied for function fn_resolver_taller_id".
-- Se pasa a SECURITY DEFINER (se ejecuta como su propietario). Sigue sin ser
-- invocable por RPC (EXECUTE retirado; control 5 del test RLS).
-- =============================================
ALTER FUNCTION public.fn_sincronizar_taller_id() SECURITY DEFINER;
