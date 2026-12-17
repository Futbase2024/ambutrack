# Taller: Jefe de Mantenimiento + rol Mecánico

> Fecha: 17/12/2026 · Estado: **PLAN (pendiente de aprobación)**
> Ámbito: BD (Supabase) + web + móvil

## Decisiones del usuario (17/12)

| # | Pregunta | Decisión |
|---|----------|----------|
| a | ¿Quién lleva las órdenes de reparación? | **Nuevo rol `mecanico`**; lo usan él y el Jefe de Mantenimiento (web y móvil) |
| b | Al finalizar la orden, ¿se resuelve la avería sola? | **No: lo confirma el jefe** |
| c | Avería crítica ("no puede circular") | **Solo avisa** (no bloquea el vehículo) |

## Situación actual (resumen)

- Avería (`incidencias_vehiculos`): reportada → enRevision → enReparacion → resuelta → cerrada.
  Aviso a admin + jefe_mantenimiento al crear y al conductor en enReparacion/resuelta.
- Orden (`tordenes_reparacion`): abierta → en_proceso → esperando_repuestos → finalizada → cerrada | anulada.
  Solo existe en web. 0 órdenes en BD. Al finalizar copia coste/solución a la avería, sin cambiar estado.
- Paso a "En reparación" al crear orden: lo hace **el cliente web**, no la BD.
- Rol `tecnico`: en web = mecánico de taller (~70 políticas RLS y 7 funciones lo usan);
  en móvil `rol_label` lo muestra como "Técnico en Emergencias Sanitarias". **Ambigüedad.**
- 1 usuario activo con rol `tecnico`. 18 averías en `reportada`, 240 alertas activas.

## Decisión técnica propuesta: renombrar `tecnico` → `mecanico`

Crear `mecanico` y dejar `tecnico` duplicaría permisos y mantendría la ambigüedad.
Se propone **migrar** `tecnico` → `mecanico`:

- CHECK de `usuarios.rol`, fila en `roles`, `usuarios.rol` y `usuario_roles` existentes.
- Reescribir las ~70 políticas y 7 funciones que contienen `'tecnico'`.
- Revisar permisos del mecánico: **quitarle el almacén sanitario** (productos, stock, entradas,
  transferencias, proveedores sanitarios), que hoy hereda `tecnico` y es de farmacia
  (ver decisión 10/12 en repuestos_taller_catalogo.md). Mantener: vehículos (lectura + km/estado),
  averías, órdenes, repuestos de orden, catálogo de repuestos de taller, talleres, mantenimientos, ITV, documentos.
- Web `UserRole.tecnico` → `UserRole.mecanico` ('Mecánico'); móvil `rol_label` deja de mapear `tecnico` a TES.

## Fase 1 — BD: flujo avería ↔ orden y avisos

1. **Asignación**: `incidencias_vehiculos.asignado_a` (existe, sin uso) y nuevo `tordenes_reparacion.asignado_a`
   (uuid → usuarios). Al asignar → notificación + push al mecánico.
2. **Crear orden desde avería en BD**: RPC `fn_taller_crear_orden_desde_averia(p_incidencia, p_taller, p_asignado, ...)`
   que crea la orden y pasa la avería a `enReparacion` (si estaba en reportada/enRevision). Web y móvil la usan.
3. **Cambio de estado de orden**: RPC `fn_taller_cambiar_estado_orden(p_orden, p_estado, p_nota)` con transiciones válidas:
   ```
   abierta → en_proceso | anulada
   en_proceso → esperando_repuestos | finalizada | anulada
   esperando_repuestos → en_proceso | anulada
   finalizada → cerrada (solo jefe) | en_proceso (reabrir, solo jefe)
   ```
   Mecánico: abierta/en_proceso/esperando_repuestos/finalizada. Jefe: todo.
4. **Orden finalizada → aviso al jefe** ("Orden OR-xxx finalizada: confirma la resolución de la avería").
   La avería **no** cambia de estado (decisión b). El jefe la resuelve desde la ficha de la avería
   (prerrellenando solución/coste desde la orden, ya lo hace el trigger actual).
5. **Avería crítica → aviso a jefe_trafico** además de mantenimiento (decisión c, sin bloquear vehículo).
6. **Aviso al conductor también en `enRevision`** ("Recibida, la estamos revisando") y en `cerrada`.
7. **Escalado**: en el cron de las 05:00 (o uno horario), avería `critica`/`alta` en `reportada` > N horas →
   recordatorio al jefe (nuevo tipo de alerta `averia_sin_atender`). N configurable en
   `empresas.configuracion.parametros` (por defecto 4 h crítica, 24 h alta).
8. Historial de la orden vía `audit_log` (ya existe `fn_audit_row`) → RPC de línea de tiempo como `fn_jm_historial_incidencia`.

## Fase 2 — Web

1. Rol Mecánico en `UserRole`, `role_permissions`, `crud_permissions`, permisos editables, usuarios y dashboard
   (menú: Taller › Órdenes, Repuestos; Flota › Averías; sin almacén sanitario).
2. Averías: botón "Asignar" + columna "Asignado"; "Crear orden" vía nueva RPC (quitar `averiaTrasCrearOrden` del cliente).
3. Órdenes (kanban): asignar mecánico, transiciones vía RPC, filtro "Mis órdenes" para el mecánico,
   aviso visible "Finalizada — pendiente de confirmar avería" con acceso directo a resolver la avería.
4. Programar cita desde web usando `fn_jm_programar_cita` (aviso a tráfico igual que móvil).
5. Alertas: acciones masivas (resolver/posponer seleccionadas) y agrupación por vehículo.

## Fase 3 — Móvil, modo Jefe de Mantenimiento

1. Ficha de avería: "Asignar mecánico" y "Crear orden" (sheet con taller, mecánico, prioridad).
2. Nueva sección/página **Órdenes** (segmentos Abiertas / En curso / Esperando repuestos / Finalizadas):
   detalle, cambio de estado, repuestos de la orden, cerrar o reabrir.
3. Banner en Inicio: "N órdenes finalizadas pendientes de confirmar".
4. Push pulsable → abre la avería/orden (revisar deep link de `push_notifications_service`).

## Fase 4 — Móvil, nuevo modo **Mecánico** (`/mecanico`)

`ModoApp.mecanico` (roles: admin, jefe_mantenimiento, mecanico). Barra inferior:

| Pestaña | Contenido |
|---------|-----------|
| Inicio | Mis órdenes de hoy, averías asignadas, repuestos pendientes de recibir |
| Órdenes | Mis órdenes (y sin asignar, para cogerlas) → detalle |
| Vehículos | Consulta de flota + ficha (reutiliza widgets JM en modo lectura) |
| Perfil | Común |

Detalle de orden (mecánico): iniciar / esperando repuestos / reanudar / finalizar; trabajos realizados,
horas de mano de obra, km de salida, fotos (bucket documentos, carpeta propia + política), repuestos
(añadir desde catálogo `trepuestos_taller`, marcar recibido/instalado → descuenta stock con el trigger existente).
Reutilizar `jefatura_stitch.dart` para el diseño.

## Orden de ejecución propuesto

1. Fase 0: migración `tecnico` → `mecanico` + limpieza de permisos (BD + web + móvil, pequeño y aislado).
2. Fase 1 (BD) completa.
3. Fase 2 web (puntos 1-3) y Fase 3 móvil JM en paralelo.
4. Fase 4 modo Mecánico.
5. Fase 2 puntos 4-5 (citas web, alertas masivas).

## Riesgos / notas

- Las políticas con `'tecnico'` se reescriben una a una: listar antes/después con `pg_policies` para no perder ninguna.
- `fn_consumir_material_servicio`, `fn_registrar_lote_vehiculo`, `fn_editar_lote_vehiculo`, `fn_sv_exigir_almacen`
  aceptan `tecnico`: comprobar si es el mecánico o el TES antes de cambiarlas (el TES es conductor por categoría, no rol).
- Multirol: destinatarios con `fn_usuario_tiene_rol(u.id, array[...])`, nunca `u.rol in (...)`.
- Multiempresa: todas las RPC nuevas con `fn_exigir_misma_empresa` / filtro `empresa_id`.

---

## Estado (17/12/2026), sin commit

- **Fase 0 (rol mecánico)**: hecha. BD (`20261217120000_rol_mecanico.sql`), edge `admin-users` v12, web y móvil.
- **Fase 1 (BD del flujo)**: hecha y probada E2E. Migraciones `20261217130000_taller_flujo_averia_orden.sql` y `20261217131000_taller_tipos_notificacion.sql`.
- **Fase 2 (web)**: hecha. Asignar mecánico, selector en la orden, transiciones por rol, "Mis órdenes", confirmar avería, línea de tiempo, programar cita y acciones masivas en alertas.
  - Sin "resolver" masivo: la BD no lo admite.
  - No se puede desasignar: `copyWith` no admite null.
- **Fase 3 (móvil JM)**: hecha.
  - `/taller/ordenes` y `/taller/ordenes/:id`.
  - Bloque Taller en la ficha de avería: asignar, órdenes y crear orden.
  - Tarjeta Taller en el Inicio.
- **Fase 4 (móvil Mecánico)**: hecha.
  - `ModoApp.mecanico` en `/mecanico`, con pestañas Inicio · Órdenes · Averías · Perfil.
  - La ficha de avería en modo mecánico no permite cerrar.
  - Quien solo es mecánico entra por defecto en `/mecanico`.
- Pendiente: probar en dispositivo y navegador.
