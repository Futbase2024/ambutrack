# Plan · Material y caducidades · Fase 1: arreglar lo roto

> **Fecha**: 04/12/2026
> **Ámbito**: BD (Supabase `ycmopmnrhrpnnzkvnihr`) + `ambutrack_core_datasource` + web (almacén, alertas) + móvil (caducidades)
> **Objetivo**: que el traspaso almacén → vehículo conserve lote y caducidad, que no haya llamadas a RPC inexistentes,
> que lo que caduca en el almacén avise y que el historial de movimientos muestre lo que de verdad pasó.
> **Fuera de alcance** (fases siguientes): solicitudes de reposición con bandeja, devolución vehículo → almacén,
> reposición atómica (retirar caducado + meter nuevo), FEFO, carga masiva de caducidades, cron/push, consumo por
> servicio, borrado de tablas antiguas.

---

## 0. Punto de partida (medido el 04/12/2026)

| Dato | Valor |
|---|---|
| `productos` / con `tiene_caducidad` | 520 / 336 |
| `plantilla_equipamiento_items` / con `requiere_caducidad` | 132 / 54 |
| `stock_vehiculo` | 3.968 filas (3.958 plantilla, 8 manual, 2 excluidas) en 60 vehículos |
| `stock_vehiculo` con fecha de caducidad / con lote | 14 / 6 |
| Filas de plantilla que piden caducidad y no la tienen | 1.613 |
| `almacenes` / `stock` (almacén) | 1 ("Base Central") / 4 filas |
| `movimientos_stock` | 7 (todos traspasos a vehículo guardados como `salida`) |
| `alertas_stock` | 0 (ningún cron llama a `generar_alertas_stock`) |

Restricciones que condicionan el diseño:

- `stock_vehiculo`: único `(vehiculo_id, producto_id, lote)` (NULLS DISTINCT) y único `(vehiculo_id, plantilla_item_id)`
  si hay plantilla. Hay una sola fila de plantilla por ítem y vehículo.
- `stock`: único `(id_almacen, id_producto, lote, numero_serie)` NULLS NOT DISTINCT.
- `movimientos_stock.tipo` CHECK: `entrada | salida | ajuste | caducidad | transferencia`.
- `trg_stock_vehiculo_proteger_plantilla` solo bloquea a `authenticated`/`anon`. Las RPC `SECURITY DEFINER` no se ven
  afectadas.
- Las vistas de alertas son `security_invoker`, así que la RLS multiempresa se aplica sola.

---

## 1. Errores que corrige esta fase

| # | Error | Efecto hoy |
|---|---|---|
| E1 | `transferir_stock_a_vehiculo` busca la fila destino solo por producto (`LIMIT 1`) | Mezcla lotes; la caducidad del material nuevo se pierde si ya existía el producto |
| E2 | Lote y caducidad llegan como parámetros del cliente, no de la fila origen | Se pueden desincronizar del almacén |
| E3 | El movimiento se guarda como `salida` con `vehiculo_id = NULL` | No aparece en el historial del vehículo |
| E4 | `TipoMovimientoStock.fromCode` solo entiende `TRANSFERENCIA_A_VEHICULO`… y la BD guarda `salida`, `caducidad`… | **Todos** los movimientos se ven como "Ajuste de Inventario" y el filtro "Transferencias" sale vacío |
| E5 | `transferir_stock_entre_almacenes` no existe en la BD | Error si se llama; hoy no hay UI que lo llame (bloc/repo/datasource muertos) |
| E6 | `vw_alertas_caducidad_activas` no mira `stock` (almacén) | Lo que caduca en Base Central no avisa |
| E7 | El móvil lee `alertas_stock` (siempre vacía) | Código muerto y una consulta inútil en cada carga |

---

## 2. Decisiones (confirmadas el 04/12/2026: D1-A, D2-A, D3 recomendada)

### D1 · ¿Dónde cae un lote nuevo si el vehículo ya tiene ese producto por plantilla?

La fila de plantilla es única por ítem y vehículo, así que un segundo lote no puede colgar de la misma plantilla.

| Opción | Qué hace | Pros | Contras |
|---|---|---|---|
| **A (recomendada para F1)** | Si la fila de plantilla **no tiene lote ni caducidad**, la "adopta": suma cantidad y guarda lote y caducidad. Si ya tiene **otro** lote, crea una fila `manual` aparte con ese lote | Cambio pequeño; la vista del vehículo y la conformidad con la plantilla siguen funcionando; cada lote conserva su caducidad | Un segundo lote queda como fila `manual` fuera de la cuenta de la plantilla |
| B | Siempre crea una fila nueva por lote | Trazabilidad pura | Rompe la conformidad con la plantilla (la fila de plantilla se queda a 0) |
| C | Tabla hija `stock_vehiculo_lotes` bajo la fila de plantilla | Modelo correcto a largo plazo | Cambio grande (vistas, móvil, web, checklist): mejor en Fase 2 |

> Con A, cuando la fila de plantilla tiene unidades heredadas sin lote (la plantilla las sembró con
> `cantidad_requerida`), se suman al lote nuevo. Es aceptable porque esas unidades no tienen fecha conocida, y lo
> dejamos anotado como deuda para la opción C.

### D2 · Transferencia entre almacenes

| Opción | Qué hace |
|---|---|
| **A (recomendada)** | Borrar el camino muerto (evento, handler, repo, contrato y datasource). Solo hay un almacén y ninguna pantalla lo usa. Se rehace en Fase 2 si se crean más bases |
| B | Crear la RPC ahora (conservando lote y caducidad) aunque no tenga UI |

### D3 · `alertas_stock` / `generar_alertas_stock`

**Recomendado:** dejar de leerlas en el móvil ya (F1) y borrar la tabla y la función en Fase 4 junto con el resto de
tablas antiguas. El estado de caducidad ya se calcula por fecha en el móvil y en las vistas.

---

## 3. Tareas

### T1 · BD: reescribir `transferir_stock_a_vehiculo` (E1, E2, E3)

Migración `20261204xxxxxx_transferir_stock_a_vehiculo_por_lote.sql`:

1. **Firma nueva**: `(p_stock_id uuid, p_vehiculo_id uuid, p_cantidad integer, p_motivo text)`.
   `DROP` de la anterior (6 parámetros). Lote y caducidad se leen de la fila origen de `stock`.
2. Se mantienen las comprobaciones actuales: `fn_exigir_misma_empresa` en `stock` y `tvehiculos`, rol
   `admin | jefe_mantenimiento | tecnico`, cantidad > 0, `FOR UPDATE` sobre el origen y stock suficiente.
3. Resolución del destino (con `FOR UPDATE`), en este orden:
   1. Fila del vehículo con mismo producto y `lote IS NOT DISTINCT FROM v_lote` y no excluida → **sumar**.
      Si su `fecha_caducidad` es NULL, se rellena con la del origen.
   2. (D1-A) Fila de plantilla del producto, no excluida, con `lote IS NULL AND fecha_caducidad IS NULL` →
      **adoptar**: sumar y guardar lote y caducidad.
   3. Si no hay ninguna → **insertar** fila `origen = 'manual'` con lote y caducidad.
4. Restar del origen (`stock.cantidad_actual`). El trigger de precio total ya recalcula.
5. Movimiento: `tipo = 'transferencia'`, `vehiculo_id = p_vehiculo_id`, `vehiculo_destino_id = p_vehiculo_id`,
   `id_almacen_origen`, `stock_vehiculo_id`, `lote`, `cantidad`, `cantidad_anterior` y `cantidad_nueva` (lado del
   vehículo), `usuario_id = auth.uid()`.
6. Devuelve JSON con `stock_vehiculo_id`, `accion` (`sumado | adoptado | creado`) y `stock_almacen_restante`.
7. `GRANT EXECUTE` solo a `authenticated`, como el resto de las RPC.

**Corrección de datos** (en la misma migración): los 7 movimientos `salida` con `vehiculo_destino_id` pasan a
`tipo = 'transferencia'` y `vehiculo_id = vehiculo_destino_id`.

### T2 · Core datasource: tipos de movimiento (E4) y firma nueva (T1)

- `movimiento_stock_supabase_model.dart` → traducir el código de la BD a enum de forma explícita:

  | BD (`tipo`) | Condición | Enum |
  |---|---|---|
  | `transferencia` | `vehiculo_destino_id` y `id_almacen_origen` | `transferenciaAVehiculo` |
  | `transferencia` | `id_almacen_destino` sin almacén origen | `transferenciaDeVehiculo` |
  | `transferencia` | resto | `transferenciaEntreVehiculos` |
  | `salida` | `vehiculo_destino_id` (histórico) | `transferenciaAVehiculo` |
  | `salida` | resto | `consumoServicio` |
  | `entrada` | — | `entradaCompra` |
  | `caducidad` | — | `bajaCaducidad` |
  | `ajuste` | — | `ajusteInventario` |

  Los códigos en mayúsculas siguen aceptándose, para no romper nada. `toJson` escribe el código válido para el CHECK
  de la BD.
- `almacen/.../supabase_stock_datasource.dart` → `transferirAVehiculo` sin `lote`/`fechaCaducidad` y con `cantidad`
  entera. Se ajusta el contrato `almacen/stock_contract.dart`.
- (D2-A) Se eliminan `transferirEntreAlmacenes` del contrato y del datasource.
- Tests unitarios del mapeo en el paquete (una tabla de casos).

### T3 · Web almacén

- `stock_repository.dart` / `stock_repository_impl.dart` / `stock_event.dart` / `stock_bloc.dart`: firma nueva y
  (D2-A) sin la transferencia entre almacenes.
- `stock_transferencia_form_dialog.dart` (325 líneas): deja de enviar lote y caducidad y **muestra** el lote y la
  caducidad del origen como dato de solo lectura ("Se trasladará el lote X, caduca el dd/mm/aaaa"). No puede pasar de
  350 líneas; si se acerca, se extrae la ficha a un widget propio.
- Diálogo de resultado: con `accion = creado` se avisa de que el lote se añadió como línea aparte del vehículo.

### T4 · BD + web: alertas de caducidad del almacén (E6)

1. `vw_alertas_caducidad_activas`: nuevo bloque `material_almacen`, agrupado por almacén igual que `equipamiento`.
   Toma `stock` con `activo` y `cantidad_actual > 0`, con `fecha_caducidad <= CURRENT_DATE + 30` y producto que
   `tiene_caducidad`, e **incluye los ya caducados**. Formato: `entidad_id = almacen.id`,
   `entidad_key = 'ALMACEN:'||id`, `tabla_origen = 'stock'`, misma severidad y prioridad que `equipamiento`.
2. `obtener_alertas_activas`: añadir `(v.tipo_alerta = 'material_almacen' AND v.dias_restantes <= 30)`.
3. Core: `AlertaTipo.materialAlmacen` en `alerta_caducidad_entity.dart` + mapeos en
   `alerta_caducidad_supabase_model.dart` y `supabase_alertas_caducidad_datasource.dart`.
4. Web (`features/alertas_caducidad`): casos nuevos en los `switch` de `alertas_dialogo_inicial.dart`,
   `alertas_vencidas_hoy_dialog.dart`, `alertas_proximas_banner.dart` y `helpers/alerta_helpers.dart` (icono
   `Icons.warehouse_outlined`, color `AppColors`, etiqueta "Material en almacén"). Al pulsar se navega a Almacén → Stock.
5. Revisar si `notificacion_tipo_config.dart` / `top_bar_actions.dart` hacen un `switch` exhaustivo sobre `AlertaTipo`.

> Nota: el bloque `equipamiento` actual ya incluye los caducados (filtra `fecha <= hoy+30`, sin límite inferior).
> El de almacén debe comportarse igual.

### T5 · Móvil: dejar de leer `alertas_stock` (E7)

- `CaducidadesRepository.getAlertasCaducidad` y `resolverAlerta`: eliminar, junto con su uso en `CaducidadesBloc`
  (`cargarAlertas`, `resolverAlerta`, campo `alertas` del estado). El estado de cada ítem ya se calcula por fecha.
- Regenerar el freezed de `caducidades_event` / `caducidades_state` (**build_runner con autorización**).
- Dentro de lo que tocamos: el `CaducidadesBloc` antiguo de `vehiculo/`, que sigue registrado en `injection.dart`
  (pendiente 4.5 de la auditoría), se quita **si** `injection.dart` ya no tiene cambios sin commit de otro trabajo.

---

## 4. Orden y dependencias

```
T1 (BD RPC + datos) ──► T2 (core) ──► T3 (web almacén)
                          │
T4.1-2 (BD vista) ──────► T4.3 (core) ──► T4.4-5 (web alertas)
T5 (móvil) — independiente
```

Un único commit por bloque: `fix(stock): …` (T1-T3), `feat(alertas): caducidades del almacén` (T4),
`refactor(caducidades): …` (T5).

---

## 5. Verificación

### SQL (rama o transacción con `ROLLBACK`)

| Caso | Esperado |
|---|---|
| Traspaso de un producto que el vehículo **no** tiene | Fila `manual` nueva con lote y caducidad del origen; `accion = creado` |
| Traspaso a fila de plantilla sin lote ni fecha | Misma fila, cantidad sumada, lote y fecha rellenados; `accion = adoptado` |
| Segundo traspaso del **mismo** lote | Suma en la misma fila; `accion = sumado` |
| Traspaso de **otro** lote del mismo producto | Fila aparte; las dos caducidades se conservan |
| Cantidad > stock | Excepción "Stock insuficiente", sin cambios |
| Usuario de otra empresa / rol conductor | Excepción de permisos |
| Movimiento generado | `tipo = transferencia`, `vehiculo_id` relleno, `empresa_id` correcto |
| `vw_alertas_caducidad_activas` con un lote del almacén que caduca en 10 días y otro ya caducado | Una fila `material_almacen` por almacén con la fecha mínima |

### Código

- `flutter analyze` en `packages/ambutrack_core_datasource`, `apps/web` y `apps/mobile` → 0 avisos.
- Tests del mapeo de tipos (core) y del `CaducidadesBloc` (móvil, flutter_test + mocktail, sin bloc_test).
- `get_advisors` de Supabase (seguridad) sin avisos nuevos.

### Manual

- Web → Almacén → Transferir a vehículo: ver lote y caducidad, confirmar y revisar la pestaña Equipamiento del vehículo.
- Web → Movimientos: los 7 históricos aparecen como "Transferencia a Vehículo" y el filtro funciona.
- Web → diálogo de alertas al entrar: aparece "Material en almacén" si hay caducidades.
- Móvil → Caducidades del vehículo: carga igual que antes, sin errores.

---

## 6. Riesgos

| Riesgo | Mitigación |
|---|---|
| Cambiar la firma de la RPC rompe clientes desplegados (web en Cloudflare) | Desplegar la web justo después de la migración, o dejar 48 h una versión puente con los 6 parámetros que ignore `p_lote` y `p_fecha_caducidad` |
| `injection.dart` y otros archivos del móvil tienen cambios sin commit de otro trabajo | Tocar solo lo imprescindible y no mezclar commits |
| D1-A suma unidades "fantasma" de la plantilla a un lote real | Queda documentado; se resuelve con la opción C en Fase 2 |

---

## 7. Estado (04/12/2026): implementado, sin commit

| Tarea | Estado | Notas |
|---|---|---|
| T1 | ✅ | Migración `20261204280000_transferir_stock_a_vehiculo_por_lote.sql`. **Desviación:** se conserva la firma de 6 parámetros (`p_lote` y `p_fecha_caducidad` se ignoran) para no romper la web desplegada; quitarlos cuando la web nueva esté publicada. Se corrigieron los 7 movimientos históricos. Casos probados con rollback: adoptado, sumado, creado (otro lote), sin lote por fecha, stock insuficiente, cantidad decimal, rol conductor |
| T2 | ✅ | Además: el modelo leía `id_producto` (la columna es `producto_id`) y **todas** las lecturas de movimientos fallaban. Corregido, y añadidos `vehiculo_id`/`vehiculo_destino_id`. 10 tests de mapeo |
| T3 | ✅ | Formulario extraído a `form/stock_transferencia_form_body.dart` (límite de líneas). **Desviación:** en vez de un aviso tras guardar, el diálogo explica antes de confirmar dónde irá el lote. El panel de detalle del movimiento muestra el vehículo |
| T4 | ✅ | Migración `20261204290000_alertas_caducidad_material_almacen.sql`. Vista compactada y comprobada contra la anterior (200 filas, 0 diferencias). Además, el CHECK de `ambutrack_alertas_caducidad_vistas` no admitía `documentacion` ni `material_almacen` |
| T5 | ✅ | El bloc antiguo de `vehiculo/` **no** se ha quitado: `injection.dart` tiene cambios sin commit de otro trabajo |

Verificación: `flutter analyze` web 0, móvil 0 y paquete sin avisos nuevos (32 previos en otros módulos). Tests: paquete 11/11, móvil 95/95, web almacén 8/8.

Pendientes detectados (fuera de F1):
- `AlertaTipo` no tiene `documentacion`: esas alertas se muestran como ITV (fallback del modelo) y se marcan como vistas con tipo `itv`.
- Primera alerta real de almacén: lote `ltjsnala` en Base Central, caducado el 26/06/2026.
