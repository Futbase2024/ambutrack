-- =============================================
-- RENDIMIENTO (auditoría 2026-12, punto 2.5): índices duplicados
--
-- 26 parejas de índices btree idénticos (misma tabla y columnas). Cada uno se
-- mantiene en cada escritura sin aportar nada. Criterio:
--   - Si uno respalda una restricción UNIQUE/PK, se conserva ese.
--   - Si ninguno, se conserva el más usado (pg_stat_user_indexes.idx_scan).
-- =============================================

-- Duplican una restricción UNIQUE
DROP INDEX IF EXISTS public.idx_umbrales_config_usuario;
DROP INDEX IF EXISTS public.idx_ambutrack_tipos_documento_vehiculo_codigo;
DROP INDEX IF EXISTS public.idx_certificaciones_codigo;
DROP INDEX IF EXISTS public.idx_empresas_cif;
DROP INDEX IF EXISTS public.idx_entradas_numero;
DROP INDEX IF EXISTS public.idx_proveedores_codigo;
DROP INDEX IF EXISTS public.idx_servicios_codigo;
DROP INDEX IF EXISTS public.idx_tespecialidades_nombre;
DROP INDEX IF EXISTS public.idx_tmotivos_cancelacion_nombre;
DROP INDEX IF EXISTS public.idx_transferencias_numero;
DROP INDEX IF EXISTS public.idx_traslados_codigo;
DROP INDEX IF EXISTS public.idx_tsit_laboral_codigo;
DROP INDEX IF EXISTS public.idx_ttipos_paciente_nombre;
DROP INDEX IF EXISTS public.idx_ttipos_traslado_nombre;
DROP INDEX IF EXISTS public.idx_tvehiculos_matricula;
DROP INDEX IF EXISTS public.idx_usuarios_dni;

-- Parejas sin restricción: se conserva el más usado (indicado entre paréntesis)
DROP INDEX IF EXISTS public.idx_movimientos_fecha;                -- (idx_movimientos_created_at)
DROP INDEX IF EXISTS public.idx_pacientes_localidad_id;           -- (idx_pacientes_localidad)
DROP INDEX IF EXISTS public.idx_registros_horarios_personal_id;   -- (idx_registros_horarios_personal)
DROP INDEX IF EXISTS public.idx_registros_horarios_fecha;         -- (idx_registros_horarios_fecha_hora, 296 usos)
DROP INDEX IF EXISTS public.idx_stock_vehiculo;                   -- (ix_stock_vehiculo_vehiculo, 17316 usos)
DROP INDEX IF EXISTS public.idx_traslados_servicio;               -- (idx_traslados_id_servicio_recurrente)
DROP INDEX IF EXISTS public.idx_traslados_paciente;               -- (idx_traslados_id_paciente)
DROP INDEX IF EXISTS public.idx_traslados_vehiculo;               -- (idx_traslados_id_vehiculo)
DROP INDEX IF EXISTS public.idx_traslados_conductor;              -- (idx_traslados_id_conductor)
DROP INDEX IF EXISTS public.idx_tusuarios_empresa_id;             -- (idx_usuarios_empresa_id)
