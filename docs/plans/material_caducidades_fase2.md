# Plan · Material y caducidades · Fase 2: ciclo de reposición

> **Fecha**: 10/12/2026 · **Estado**: implementada el 10/12/2026 (T1–T7), sin commitear
> **Ámbito**: BD (Supabase `ycmopmnrhrpnnzkvnihr`) + `ambutrack_core_datasource` + móvil (técnico y jefe de
> mantenimiento) + web (almacén)
> **Objetivo**: que el material que caduca o falta en un vehículo se pida, se sirva y quede trazado por lote, sin pasos
> manuales ni datos sueltos.
> **Fuera de alcance** (fases siguientes): carga masiva de caducidades (F3), cron/push de caducidades (F3), consumo
> por servicio, recepción de compras, nº de serie, dashboard y borrado de tablas antiguas (F4).

---

## 0. Punto de partida (medido el 10/12/2026)

| Dato | Valor |
|---|---|
| `stock_vehiculo` | 4.034 filas · 15 con fecha · 6 con lote · 8 manuales |
| Estado de dotación (`v_stock_vehiculo_estado`) | ok 2.020 · sin fecha 1.639 · sin adjunto 305 · caducado 9 · próximo 1 · no lleva 58 · excluido 2 |
| Almacén (`stock`) | 1 almacén ("Base Central") · 4 lotes · 37 uds |
| `movimientos_stock` | 7, todos `transferencia` (Fase 1 los corrigió) |
| Tablas de solicitudes / reposición / devolución | **Ninguna** |
| RPC de stock | `transferir_stock_a_vehiculo` (F1), `registrar_movimiento_stock`, `fn_resumen_stock_vehiculos` |

## 1. Problemas que resuelve esta fase

| # | Problema | Efecto hoy |
|---|---|---|
| P1 | "Solicitar reposición" (móvil, caducidades) llama a `registrarStockManual` con **cantidad 0** | Suma 0 a la fila o crea una fila manual vacía. **Nadie recibe la solicitud** |
| P2 | Un vehículo no puede tener dos lotes en la misma línea de plantilla (único `vehiculo_id, plantilla_item_id`) | El segundo lote va a una fila `manual` fuera de la dotación (deuda D1-A de F1); unidades sin lote se mezclan con el lote nuevo |
| P3 | Reponer lo caducado son dos pasos sueltos (editar fecha/cantidad + transferir) | Se puede quedar a medias; no queda registro de la baja por caducidad |
| P4 | No hay devolución vehículo → almacén | El material que sobra o se cambia de vehículo se ajusta a mano y se pierde el lote |
| P5 | Al transferir, el usuario elige el lote a ciegas | Sale antes un lote que caduca más tarde (sin FEFO) |

---

## 2. Decisiones (confirmadas el 10/12/2026: D1-A tabla de lotes, D2-A móvil y web, D3-A baja directa, D4-A FEFO preseleccionado)

### D1 · Varios lotes en una línea de plantilla (P2)

| Opción | Qué hace | Pros | Contras |
|---|---|---|---|
| **A · Tabla hija `stock_vehiculo_lotes` (recomendada)** | Cada línea de `stock_vehiculo` tiene N lotes (lote, caducidad, cantidad). Un trigger mantiene en la fila padre `cantidad_actual = suma` y `fecha_caducidad = la más próxima` | Vistas, web, móvil, checklist y conformidad con la plantilla **siguen funcionando igual** (leen la fila padre). Trazabilidad completa por lote | Una tabla y un trigger nuevos; la UI de lotes es nueva |
| B · Varias filas por ítem de plantilla | Quitar el único por plantilla y agregar en la vista | Sin tabla nueva | Cambia la forma de la vista: hay que tocar todas las pantallas que la leen |
| C · Dejarlo como en F1 | — | Nada que hacer | Sigue la deuda: lotes como filas manuales fuera de la dotación |

### D2 · Quién pide y quién sirve (P1)

| Opción | Flujo |
|---|---|
| **A (recomendada)** | Técnico (móvil) pide desde Caducidades o la dotación → **bandeja** en Jefe de Mantenimiento (móvil, pestaña Almacén) y en la web (Almacén) → el jefe **sirve** (elige lote, FEFO preseleccionado) o **rechaza** con motivo. Avisos: nueva solicitud a jefes de mantenimiento; servida/rechazada al solicitante |
| B | Igual, pero la bandeja solo en la web | Menos trabajo; el jefe no puede servir desde el móvil |

### D3 · Qué pasa con lo caducado al reponer (P3)

| Opción | Qué hace |
|---|---|
| **A (recomendada)** | "Reponer" en una sola operación: **baja** del lote caducado (movimiento `caducidad`, sale del vehículo y no vuelve) + **transferencia** del lote nuevo desde el almacén. Todo o nada |
| B | Igual, pero lo caducado vuelve al almacén como lote caducado para destruirlo allí | Más control del residuo, un paso más |

### D4 · FEFO al transferir o servir (P5)

| Opción | Qué hace |
|---|---|
| **A (recomendada)** | El lote que antes caduca sale **preseleccionado**; se puede cambiar, y si se elige otro se pide motivo (queda en el movimiento) |
| B | Obligatorio: solo se puede sacar el que antes caduca |
| C | Solo ordenar los lotes por caducidad, sin preselección |

> La devolución vehículo → almacén (P4) no necesita decisión: movimiento `transferencia` con `id_almacen_destino`,
> conserva lote y caducidad, y se ofrece desde la ficha del lote (web y jefe de mantenimiento móvil).

---

## 3. Tareas (con las recomendaciones; se ajustan si cambian las decisiones)

### T1 · BD: lotes por línea (D1-A)
- Tabla `stock_vehiculo_lotes (id, empresa_id, stock_vehiculo_id, lote, fecha_caducidad, cantidad, created_at, updated_at)`,
  único `(stock_vehiculo_id, lote)` NULLS NOT DISTINCT, RLS `p_empresa` + roles como `stock_vehiculo`.
- Trigger que recalcula en la fila padre `cantidad_actual`, `fecha_caducidad` (mínima con cantidad > 0) y `lote`
  (el de la fecha mínima) al cambiar lotes.
- Migración de datos: cada fila actual con lote o fecha → un lote. Las filas manuales creadas por D1-A (F1) cuyo
  producto ya tiene fila de plantilla en el vehículo se pasan como lote de esa fila y se borran.
- `transferir_stock_a_vehiculo` escribe en lotes (suma si existe el lote, crea si no) en vez de adoptar/crear filas.
- Edición manual de caducidad desde el móvil: pasa a editar el lote, no la fila padre.

### T2 · BD: solicitudes (D2)
- Tabla `solicitudes_reposicion (id, empresa_id, vehiculo_id, stock_vehiculo_id, producto_id, cantidad, motivo,
  estado pendiente|servida|rechazada|anulada, solicitado_por, resuelto_por, resuelta_at, motivo_rechazo, created_at)`.
- RPC `fn_solicitar_reposicion`, `fn_servir_reposicion(p_id, p_stock_id, p_motivo_no_fefo)`,
  `fn_rechazar_reposicion(p_id, p_motivo)`, `fn_anular_reposicion(p_id)` (solo el solicitante, si sigue pendiente).
- Notificaciones: nuevos tipos en el CHECK de `tnotificaciones` (`reposicion_solicitada`, `reposicion_resuelta`).

### T3 · BD: reponer y devolver (D3, P4)
- `fn_reponer_lote(p_lote_vehiculo_id, p_stock_id, p_cantidad)`: baja del caducado (`caducidad`) + transferencia
  (FEFO) en una transacción.
- `fn_devolver_a_almacen(p_lote_vehiculo_id, p_cantidad, p_motivo)`.
- FEFO (D4): función `fn_lote_fefo(p_producto_id)` y `p_motivo_no_fefo` obligatorio si el lote no es el primero.

### T4 · Core
- Entidades/modelos: `LoteVehiculoEntity`, `SolicitudReposicionEntity`; datasource `reposicion` (contrato, Supabase,
  factory). `StockVehiculoEntity` gana `lotes` (opcional).
- Quitar `solicitarReposicion` vía `registrarStockManual`.

### T5 · Móvil técnico (caducidades)
- "Solicitar reposición" crea una solicitud real; lista "Mis solicitudes" con estado.
- Detalle de caducidad: lotes de la línea; editar caducidad por lote.

### T6 · Móvil jefe de mantenimiento
- Almacén: bandeja de solicitudes (pendientes primero) → servir (lote FEFO preseleccionado) o rechazar.
- Ficha de vehículo / dotación: reponer caducado y devolver al almacén.

### T7 · Web almacén
- Bandeja de solicitudes; transferir con FEFO; devolución; lotes en la pestaña Equipamiento del vehículo.

## 4. Orden

```
T1 (lotes) ──► T3 (reponer/devolver) ──┐
T2 (solicitudes) ──────────────────────┼──► T4 (core) ──► T5 (móvil técnico)
                                       │                  T6 (móvil jefe)
                                       └────────────────► T7 (web)
```

Commits por bloque: `feat(stock): lotes por línea de dotación`, `feat(stock): solicitudes de reposición`,
`feat(stock): reponer caducado y devolver al almacén`, más uno por app.

## 5. Verificación
- SQL con `ROLLBACK`: suma de lotes = cantidad padre; fecha padre = mínima; transferir mismo/otro lote; reponer
  (baja + entrada, todo o nada); devolver; FEFO con y sin motivo; solicitud → servir/rechazar/anular; permisos
  (conductor no sirve, otra empresa nada); notificaciones creadas.
- `flutter analyze` core, web y móvil → 0. Tests de entidades/mapeos y blocs (flutter_test + mocktail).
- `get_advisors` sin avisos nuevos.

## 6. Riesgos
| Riesgo | Mitigación |
|---|---|
| El trigger de agregados choca con `trg_stock_vehiculo_proteger_plantilla` o con escrituras directas a `cantidad_actual` desde web/móvil | Revisar todos los `update` a `stock_vehiculo` antes; las escrituras directas pasan a lotes |
| Web desplegada usa la RPC de transferencia | Mantener la firma; cambia solo el destino interno |
| Migrar filas manuales de F1 a lotes | Probar con `ROLLBACK` y contar antes/después |

## 7. Estado de la implementación (10/12/2026)

- **BD (aplicado)**:
  - Migraciones `20261210170000_material_fase2_lotes.sql`, `20261210171000_material_fase2_solicitudes.sql` y `20261210172000_material_fase2_fefo_misma_fecha.sql`.
  - Backfill de 3.974 lotes y fusión de las 2 filas manuales duplicadas.
  - Pruebas en transacción con ROLLBACK superadas: FEFO, reponer, devolver, solicitar, servir, rechazar y anular, con 0 descuadres.
- **Core**: módulo `reposicion/` (entities, models, contract, impl, factory). `transferirAVehiculo` admite `motivoNoFefo`.
- **Móvil técnico**:
  - Solicitudes reales.
  - Lotes por línea con edición.
  - Pantalla "Mis solicitudes".
  - Notificaciones nuevas.
- **Móvil jefe de mantenimiento**:
  - Bandeja de solicitudes con Servir (FEFO) y Rechazar.
  - Lotes de la dotación con Reponer, Devolver y Baja.
  - Motivo fuera de FEFO al transferir.
- **Web**:
  - `/almacen/solicitudes` (menú Almacén, módulo `almacenSolicitudes`) con Servir y Rechazar.
  - Motivo fuera de FEFO en la transferencia.
  - `ReposicionRepository` registrado a mano en `initializeDependencies()`, sin build_runner.
- `flutter analyze`: 0 issues en core, móvil y web.

**Pendiente**:
- Lotes con reponer/devolver en la ficha de equipamiento web (`flota_stock_vehiculo`).
- Índice único de filas manuales por (vehículo, producto) cuando la web nueva esté desplegada.
- `eliminarItem` del móvil sigue usando `registrar_movimiento_stock` con 999 uds.
