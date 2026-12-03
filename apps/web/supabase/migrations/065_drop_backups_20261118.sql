-- =============================================
-- LIMPIEZA (auditoría 2026-12, punto 1.9)
-- Copias puntuales del 18/11/2026 hechas antes de una corrección de traslados.
-- Sin clave primaria, sin políticas RLS, sin vistas ni FKs que dependan de ellas.
-- Borrado confirmado por el usuario el 02/12/2026.
-- =============================================
DROP TABLE IF EXISTS public.backup_traslados_20261118;
DROP TABLE IF EXISTS public.backup_traslados_eventos_20261118;
DROP TABLE IF EXISTS public.backup_historial_estados_traslado_20261118;
