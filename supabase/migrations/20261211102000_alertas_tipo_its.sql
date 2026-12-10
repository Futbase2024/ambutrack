-- =====================================================================================
-- talertas_mantenimiento admite el tipo 'its' (módulo ITS)
-- Requiere 20261211101000_modulo_its.sql
-- =====================================================================================
alter table public.talertas_mantenimiento drop constraint if exists talertas_mantenimiento_tipo_check;
alter table public.talertas_mantenimiento add constraint talertas_mantenimiento_tipo_check check (tipo = any (array[
  'itv', 'seguro', 'homologacion', 'mantenimiento_vehiculo', 'mantenimiento_programado', 'orden_abierta',
  'repuesto_pendiente', 'its'
]::text[]));
