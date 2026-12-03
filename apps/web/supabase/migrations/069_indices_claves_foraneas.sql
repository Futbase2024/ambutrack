-- =============================================
-- RENDIMIENTO (auditoría 2026-12, punto 2.4): índices en claves foráneas
--
-- 59 FKs sin índice que las cubra. Sin él, los JOIN/filtros por esa columna y
-- los DELETE/UPDATE en la tabla referenciada hacen un barrido completo.
--
-- Se indexan 39. Se dejan SIN índice, a propósito, las 20 FKs de auditoría
-- (created_by / updated_by): no se filtra por ellas y solo encarecerían cada
-- escritura. El linter seguirá mostrándolas como unindexed_foreign_keys.
-- =============================================
CREATE INDEX IF NOT EXISTS idx_fk_alertas_stock_producto_id ON public.alertas_stock (producto_id);
CREATE INDEX IF NOT EXISTS idx_fk_alertas_stock_resuelta_por ON public.alertas_stock (resuelta_por);
CREATE INDEX IF NOT EXISTS idx_fk_asignaciones_vehiculos_turnos_confirmada_por ON public.asignaciones_vehiculos_turnos (confirmada_por);
CREATE INDEX IF NOT EXISTS idx_fk_bases_poblacion_id ON public.bases (poblacion_id);
CREATE INDEX IF NOT EXISTS idx_fk_checklists_vehiculo_realizado_por ON public.checklists_vehiculo (realizado_por);
CREATE INDEX IF NOT EXISTS idx_fk_control_horario_acciones_registro_id ON public.control_horario_acciones (registro_id);
CREATE INDEX IF NOT EXISTS idx_fk_cuadrante_asignaciones_id_base ON public.cuadrante_asignaciones (id_base);
CREATE INDEX IF NOT EXISTS idx_fk_cuadrante_asignaciones_id_hospital ON public.cuadrante_asignaciones (id_hospital);
CREATE INDEX IF NOT EXISTS idx_fk_entradas_almacen_recibido_por ON public.entradas_almacen (recibido_por);
CREATE INDEX IF NOT EXISTS idx_fk_excepciones_calendario_base_id ON public.excepciones_calendario (base_id);
CREATE INDEX IF NOT EXISTS idx_fk_excepciones_calendario_hospital_id ON public.excepciones_calendario (hospital_id);
CREATE INDEX IF NOT EXISTS idx_fk_incidencias_vehiculos_asignado_a ON public.incidencias_vehiculos (asignado_a);
CREATE INDEX IF NOT EXISTS idx_fk_incidencias_vehiculos_reportado_por ON public.incidencias_vehiculos (reportado_por);
CREATE INDEX IF NOT EXISTS idx_fk_inicios_turno_base_id ON public.inicios_turno (base_id);
CREATE INDEX IF NOT EXISTS idx_fk_inicios_turno_companero_id ON public.inicios_turno (companero_id);
CREATE INDEX IF NOT EXISTS idx_fk_inicios_turno_registro_entrada_id ON public.inicios_turno (registro_entrada_id);
CREATE INDEX IF NOT EXISTS idx_fk_inicios_turno_turno_id ON public.inicios_turno (turno_id);
CREATE INDEX IF NOT EXISTS idx_fk_inicios_turno_vehiculo_id ON public.inicios_turno (vehiculo_id);
CREATE INDEX IF NOT EXISTS idx_fk_items_revision_producto_id ON public.items_revision (producto_id);
CREATE INDEX IF NOT EXISTS idx_fk_movimientos_stock_stock_vehiculo_id ON public.movimientos_stock (stock_vehiculo_id);
CREATE INDEX IF NOT EXISTS idx_fk_movimientos_stock_usuario_id ON public.movimientos_stock (usuario_id);
CREATE INDEX IF NOT EXISTS idx_fk_movimientos_stock_vehiculo_destino_id ON public.movimientos_stock (vehiculo_destino_id);
CREATE INDEX IF NOT EXISTS idx_fk_plantilla_checklist_vehiculo_empresa_id ON public.plantilla_checklist_vehiculo (empresa_id);
CREATE INDEX IF NOT EXISTS idx_fk_productos_proveedor_habitual_id ON public.productos (proveedor_habitual_id);
CREATE INDEX IF NOT EXISTS idx_fk_revisiones_mensuales_tecnico_id ON public.revisiones_mensuales (tecnico_id);
CREATE INDEX IF NOT EXISTS idx_fk_solicitudes_vestuario_stock_vestuario_id ON public.solicitudes_vestuario (stock_vestuario_id);
CREATE INDEX IF NOT EXISTS idx_fk_solicitudes_vestuario_vestuario_entregado_id ON public.solicitudes_vestuario (vestuario_entregado_id);
CREATE INDEX IF NOT EXISTS idx_fk_solicitudes_vestuario_vestuario_id ON public.solicitudes_vestuario (vestuario_id);
CREATE INDEX IF NOT EXISTS idx_fk_stock_proveedor_id ON public.stock (proveedor_id);
CREATE INDEX IF NOT EXISTS idx_fk_stock_vehiculo_plantilla_item_id ON public.stock_vehiculo (plantilla_item_id);
CREATE INDEX IF NOT EXISTS idx_fk_tevaluaciones_desempeno_evaluador_id ON public.tevaluaciones_desempeno (evaluador_id);
CREATE INDEX IF NOT EXISTS idx_fk_tordenes_reparacion_mantenimiento_id ON public.tordenes_reparacion (mantenimiento_id);
CREATE INDEX IF NOT EXISTS idx_fk_tordenes_reparacion_mecanico_asignado ON public.tordenes_reparacion (mecanico_asignado);
CREATE INDEX IF NOT EXISTS idx_fk_tpersonal_usuario_id ON public.tpersonal (usuario_id);
CREATE INDEX IF NOT EXISTS idx_fk_tpoblaciones_provincia_id ON public.tpoblaciones (provincia_id);
CREATE INDEX IF NOT EXISTS idx_fk_tprovincias_comunidad_id ON public.tprovincias (comunidad_id);
CREATE INDEX IF NOT EXISTS idx_fk_transferencias_stock_realizada_por ON public.transferencias_stock (realizada_por);
CREATE INDEX IF NOT EXISTS idx_fk_usuario_roles_rol_id ON public.usuario_roles (rol_id);
CREATE INDEX IF NOT EXISTS idx_fk_vacaciones_aprobado_por ON public.vacaciones (aprobado_por);
