-- =============================================
-- SEGURIDAD (auditoría 2026-12, puntos 1.10 y 1.11): notificaciones
--
-- 1. tnotificaciones tenía una política INSERT `WITH CHECK (true)` para
--    authenticated: cualquier usuario con sesión podía crear notificaciones
--    (y por tanto push) con texto libre para cualquier destinatario.
--    Ninguna app inserta directamente: todas las notificaciones salen de
--    funciones SECURITY DEFINER propiedad de postgres (que salta RLS) o de la
--    Edge Function enviar-push (service_role). La política sobra → se elimina.
--
-- 2. crear_notificacion_gestores_flota tenía dos sobrecargas (6 y 7 params).
--    Cualquier llamada con 6 argumentos era ambigua ("is not unique"). La de
--    7 tiene p_excluir_usuario_id DEFAULT NULL y cubre ambos usos → se borra
--    la de 6.
--
-- El campo `tipo` ya está limitado por el CHECK tnotificaciones_tipo_check.
--
-- Verificado en transacción: las RPC que usan las apps siguen creando avisos;
-- el INSERT directo como authenticated queda rechazado.
-- =============================================
DROP POLICY IF EXISTS tnotificaciones_insert ON public.tnotificaciones;

DROP FUNCTION IF EXISTS public.crear_notificacion_gestores_flota(text, text, text, text, text, jsonb);
