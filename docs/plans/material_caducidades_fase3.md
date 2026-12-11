# Plan · Material y caducidades · Fase 3: cargar los datos y avisar

> **Fecha**: 11/12/2026 · **Estado**: implementado (BD aplicada + web)

## Punto de partida (11/12/2026)
- 1.334 líneas de material que piden caducidad y no la tienen (de 4.031 líneas de dotación).
- Ningún aviso automático de caducidad de material (solo ITS y mantenimiento).
- El checklist es texto libre: 174 ítems activos, ninguno enlazado al catálogo.

Las fechas solo pueden salir de revisar el material en el vehículo: **no se inventan ni se rellenan con valores
por defecto**. Esta fase da herramientas para cargarlas rápido y avisa de lo que caduca.

## 1. Carga en bloque (web)
- Equipamiento del vehículo → botón **Caducidades (N)**: lista los items sin fecha (material, no excluidos,
  que piden caducidad) con cantidad, lote y fecha. Solo se guardan las filas con fecha; el resto queda pendiente.
- Ficha lateral → pestaña **Lotes**: lotes de la línea, caducidad en color y el que sale primero.

## 2. Aviso diario de caducidades
- `fn_material_caducidad_avisos()` + cron `avisos-caducidad-material` (06:15 UTC).
- Lotes de vehículos (`stock_vehiculo_lotes`) y del almacén (`stock`) con ≤30 días, ≤7 días o caducados.
- Cada lote se avisa una vez por umbral (`material_caducidad_avisos.clave`), agrupado en una notificación por
  empresa a admin, jefe de mantenimiento y responsable de farmacia (`entidad_tipo = caducidades_material`).
- La tripulación ya ve las caducidades de su vehículo al iniciar turno (`alertas_turno_sheet`).

## 3. Checklist → reposición
- `plantilla_checklist_vehiculo.producto_id` (enlace inicial automático por nombre: 12 ítems).
- Trigger `trg_checklist_ausente_solicita`: un ítem enlazado marcado **ausente** crea una solicitud de
  reposición (`fn_solicitar_reposicion`, causa `falta`). Si ya hay una pendiente o falla, el checklist se guarda igual.

## Pendiente (Fase 4)
- Pantalla para enlazar el resto de ítems del checklist con productos.
- Consumo por servicio, recepción, nº de serie, dashboard y borrado de tablas antiguas (`alertas_stock`).
