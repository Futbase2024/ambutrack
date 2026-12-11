# Plan · Material y caducidades — Fase 4 (control avanzado)

> **Fecha**: 11/12/2026 · **Estado**: implementado el 11/12/2026 (T1–T5)
> **Ámbito**: BD (Supabase `ycmopmnrhrpnnzkvnihr`) + `ambutrack_core_datasource` + web (almacén) + móvil (técnico)
> **Anterior**: `material_caducidades_fase3.md`

## 0. Punto de partida (comprobado en BD el 11/12/2026)

- `alertas_stock` (0 filas) solo la usa `generar_alertas_stock()`, sin cron. El core aún tiene `getAlertasVehiculo`,
  `getAlertasActivas` y `resolverAlerta`, pero ninguna app los llama.
- `stock_almacen` (0 filas) es una tabla antigua. El trigger `trg_actualizar_stock_desde_entrada` de
  `detalle_entradas_almacen` escribe en ella, no en `stock`: la recepción por albarán está rota (0 entradas).
- La web da de alta stock de **un producto cada vez** (`StockEntradaFormDialog`), con lote y nº de serie si el
  producto los exige (`productos.lote_obligatorio`, `numero_serie_obligatorio`). No hay recepción de una compra
  completa con proveedor y factura.
- No hay consumo de material por servicio: el stock del vehículo solo baja por caducidad, ajustes o reposición.
  `movimientos_stock` ya tiene `id_servicio`.
- Checklist ↔ producto: solo 12 de 174 ítems de `plantilla_checklist_vehiculo` tienen `producto_id`.
- El dashboard de almacén (`/almacen/dashboard`) ya existe.

## 1. Decisiones (tomadas sin el usuario, revisables)

| # | Decisión | Motivo |
|---|---|---|
| D1 | Se borran `alertas_stock`, `generar_alertas_stock`, `stock_almacen` y el trigger roto de entradas, y del core el código de alertas de stock | Vacías y sin uso; el estado de caducidad se calcula por fecha |
| D2 | **Recepción de compra** = una entrada (`entradas_almacen`, tipo `compra`, estado `recibida`) con varias líneas; cada línea suma al `stock` del almacén general (misma fila si coinciden producto, lote, caducidad y nº de serie) y deja un movimiento `entrada` con la referencia `ENT-AAAA-NNNNN` | Trazabilidad proveedor → factura → lote |
| D3 | Producto con nº de serie obligatorio: cada línea es **una unidad** con su número | Un nº de serie identifica una sola unidad |
| D4 | **Consumo por servicio**: desde el traslado, la tripulación marca el material usado de la dotación del vehículo; se descuenta por **FEFO** (antes caduca, antes sale) y se registra un movimiento `salida` con `id_servicio` = traslado | El técnico no tiene que saber el lote |
| D5 | Al guardar el consumo se puede marcar "Pedir reposición" (activado por defecto): crea un pedido con causa nueva `consumo` | Cierra el ciclo sin pasos extra |
| D6 | Enlazar checklist ↔ productos: pantalla web en Almacén, solo administración, vía RPC | Las plantillas son de la empresa y solo admin las cambia (RLS actual) |

## 2. Tareas

- **T1 · BD**: migración `20261211170000_material_fase4.sql`: limpieza (D1); `fn_recepcionar_compra`;
  `fn_consumir_material_servicio`; causa `consumo`; `fn_enlazar_item_checklist`.
- **T2 · Core**: quitar alertas de stock; `ReposicionDataSource.consumirMaterialServicio`; `CausaReposicion.consumo`;
  recepción (`fn_recepcionar_compra`) y enlace checklist ↔ producto, también en el datasource de reposición.
- **T3 · Web**: diálogo "Recepción de compra" en Stock; página "Checklist ↔ productos".
- **T4 · Móvil**: "Material usado" en el detalle del traslado.
- **T5 · Verificación**: SQL con ROLLBACK, `dart analyze` core/móvil/web, tests de cubits.

## 3. Estado (11/12/2026)

- **BD (aplicado en remoto)**: migración `20261211170000_material_fase4.sql` (en remoto como `material_fase4_limpieza`,
  `material_fase4_funciones`, `material_fase4_productos_globales` y `material_fase4_recepcion_ajustes`). Borradas
  `alertas_stock`, `v_resumen_alertas_vehiculo`, `generar_alertas_stock`, `stock_almacen` y el trigger roto de
  entradas. `productos` es un catálogo sin `empresa_id`: no se comprueba su empresa.
- **Permisos**: recepción solo `admin` y `responsable_farmacia` (no `tecnico`, aunque `fn_sv_exigir_almacen` sí lo
  admite); consumo, la tripulación del traslado (`id_conductor` / `personal_asignado`) o admin, coordinador,
  farmacia y técnico; enlace checklist ↔ producto, solo admin.
- **Pruebas SQL con ROLLBACK superadas**: consumo FEFO (2 → 1) con pedido `consumo`; consumo mayor que el stock deja
  el resto "sin stock registrado"; línea de otro vehículo rechazada; conductor no puede recepcionar ni enlazar;
  recepción de 3 líneas (`ENT-2026-00001`) que suma en la misma fila de stock por lote y crea 3 movimientos; nº de
  serie repetido y cantidad ≠ 1 con serie rechazados; DESA exige lote; admin enlaza ítem.
- **Core**: `control_material_entity.dart` y el mixin `SupabaseControlMaterial` del datasource de reposición;
  `CausaReposicion.consumo`; quitado el código de alertas de stock.
- **Web**: "Recepción de compra" en la barra del Almacén General; página `/almacen/checklist-productos` (módulo
  `almacenChecklistProductos`, farmacia la ve y admin edita). Test de validación de líneas.
- **Móvil**: "Material usado" en el detalle del traslado → `/servicios/:id/material` (feature `consumo_material`,
  DI manual). 5 tests nuevos; suite 153/153.
- **Pendiente / ideas**: informe de consumo por servicio o por vehículo en la web (los datos están en
  `movimientos_stock` con `id_servicio`); consumo offline (hoy necesita conexión).
