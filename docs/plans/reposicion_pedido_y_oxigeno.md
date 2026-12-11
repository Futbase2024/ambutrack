# Plan · Pedido de material y control de oxígeno (móvil)

> **Fecha**: 10/12/2026 · **Estado**: implementado el 10/12/2026 (T1–T6)
> **Ámbito**: BD (Supabase `ycmopmnrhrpnnzkvnihr`) + `ambutrack_core_datasource` + móvil (técnico y responsable de
> farmacia) + web (bandeja de almacén)
> **Parte de**: ciclo de reposición de la Fase 2 de material (`material_caducidades_fase2.md`)

## 0. Punto de partida

- `solicitudes_reposicion` + `fn_solicitar_reposicion` ya aceptan **cualquier producto** para un vehículo, pero el móvil
  solo pide **un producto cada vez** y **solo desde el detalle de un material con caducidad**.
- Las botellas de oxígeno están en la dotación de los 61 vehículos (`BOTELLA OXÍGENO FIJA` ×2 y
  `BOTELLA OXÍGENO PORTÁTIL (≥400 L)` ×1, categoría `GASES_MEDICINALES`), pero **no hay ningún registro de nivel**.
- Servir una solicitud exige un lote del almacén. Las botellas de oxígeno no suelen pasar por el almacén: el proveedor
  de gases cambia la vacía por una llena.

## 1. Decisiones (tomadas sin el usuario, revisables)

| # | Decisión | Motivo |
|---|---|---|
| D1 | Un **pedido** agrupa varias líneas (`solicitudes_reposicion.pedido_id`). Cada línea se sirve o rechaza por separado, como hasta ahora | No cambia la bandeja ni las RPC de servir/rechazar |
| D2 | Si un producto ya tiene una solicitud pendiente en el vehículo, esa línea **se omite** y se informa; el resto del pedido sale | Mejor que fallar el pedido entero por el índice único de pendientes |
| D3 | **Un solo aviso** por pedido a farmacia (no uno por línea) | Evita ráfagas de notificaciones |
| D4 | El pedido se hace desde la **dotación del vehículo** o desde el **catálogo** completo de productos activos | Cubre material que falta del todo o que no está en plantilla |
| D5 | Oxígeno: el técnico registra el **nivel en %** (pasos de 5, sin decimales) de cada botella. Umbral de aviso: **≤ 25 %** | Es lo que se lee en el manómetro de forma práctica |
| D6 | Una lectura ≤ 25 % crea sola una solicitud con causa `oxigeno_bajo` (cantidad = botellas bajas de ese producto), salvo que ya haya una pendiente | El técnico no tiene que acordarse de pedir |
| D7 | Nueva acción **"Atender sin almacén"**: marca la solicitud como servida sin movimiento de stock, con una nota obligatoria | Cambio de botella por el proveedor, o material servido por fuera |

## 2. Tareas

### T1 · BD
- `solicitudes_reposicion.pedido_id uuid` + índice; causa admite `oxigeno_bajo`.
- `fn_solicitar_reposicion_pedido(p_vehiculo_id, p_lineas jsonb, p_observaciones)` → `{pedido_id, creadas, omitidas[]}`.
- Tabla `lecturas_oxigeno` (empresa, vehículo, línea de dotación, producto, posición, nivel %, quién, cuándo); RLS
  `p_empresa` + lectura para todos los de la empresa; escritura solo por RPC.
- `fn_estado_oxigeno(p_vehiculo_id)`: una fila por botella (línea × posición) con la última lectura.
- `fn_registrar_oxigeno(p_vehiculo_id, p_lecturas jsonb)` → `{lecturas, solicitudes[]}`; crea solicitudes (D6).
- `fn_atender_reposicion_sin_almacen(p_id, p_nota)` (D7).

### T2 · Core (`reposicion/`)
- Entidades: `BotellaOxigenoEntity`, `ProductoCatalogoEntity`, `LineaPedidoReposicion`, `ResultadoPedidoReposicion`.
- `CausaReposicion.oxigenoBajo`; `SolicitudReposicionEntity.pedidoId`.
- Contrato e impl: `solicitarPedido`, `buscarProductos`, `getEstadoOxigeno`, `registrarOxigeno`, `atenderSinAlmacen`.

### T3 · Móvil técnico
- Nueva feature `pedido_material`: página **Pedir material** (`/vehiculo/pedir-material`) con pestañas "Del vehículo" y
  "Catálogo", buscador, selector de cantidad y causa, barra inferior "Revisar pedido (N)", hoja de revisión con
  observaciones y diálogo de resultado (creadas/omitidas).
- Nueva feature `oxigeno`: página **Oxígeno** (`/vehiculo/oxigeno`) con cada botella, último nivel y fecha, control de
  nivel y "Guardar lecturas"; resultado con las solicitudes creadas.
- Accesos en "Mi vehículo": Pedir material, Oxígeno y Mis solicitudes.

### T4 · Móvil responsable de farmacia
- Hoja de servir: botón "Atender sin almacén" con nota.

### T5 · Web
- Diálogo de servir: misma acción "Atender sin almacén".

### T6 · Verificación
- SQL en transacción con ROLLBACK: pedido con líneas nuevas y repetidas, oxígeno con niveles altos/bajos, atender sin
  almacén, permisos.
- `dart analyze` core, móvil y web → 0 avisos nuevos; tests de cubits (flutter_test + mocktail).

## 3. Estado (10/12/2026)

- **BD (aplicado en remoto)**: migraciones `20261211110000_reposicion_pedido_y_oxigeno.sql` y
  `20261211111000_oxigeno_nombre_y_orden.sql`. Pruebas en transacción con ROLLBACK superadas: pedido con líneas nuevas
  y repetidas, aviso único a farmacia, lecturas altas/bajas con solicitud automática, botella repetida o posición
  inválida rechazadas, inserción directa en `lecturas_oxigeno` denegada, conductor no puede "atender sin almacén" y
  admin sí.
- **Core**: `BotellaOxigenoEntity`, `LecturaOxigeno`, `ResultadoLecturasOxigeno`, `ProductoCatalogoEntity`,
  `LineaPedidoReposicion`, `ResultadoPedidoReposicion`; `CausaReposicion.oxigenoBajo`; `pedidoId` y `notaResolucion`.
- **Móvil**: features `pedido_material` y `oxigeno` (DI manual en `injection.dart`), rutas `/vehiculo/pedir-material`,
  `/vehiculo/oxigeno` y `/vehiculo/solicitudes`, accesos en Mi vehículo, "Sin almacén" en la bandeja de farmacia.
  13 tests nuevos; suite completa 144/144; `dart analyze lib test` sin avisos.
- **Web**: "Sin almacén" en la bandeja de solicitudes de Almacén; `dart analyze` sin avisos nuevos.
- **11/12/2026 — pendientes cerrados**:
  - Umbral configurable por empresa: `empresas.configuracion.parametros` (`oxigeno_umbral_bajo_pct`, por defecto 25;
    `oxigeno_umbral_medio_pct`, por defecto 50). `fn_estado_oxigeno`, `fn_estado_oxigeno_flota` devuelven el umbral
    por botella y `fn_registrar_oxigeno` lo usa. Se edita en web › Configuración General (solo administración).
  - Niveles de oxígeno en la ficha de vehículo de farmacia (móvil, `OxigenoVehiculoSeccion`); en web ya estaban.
  - Bandejas de solicitudes (móvil farmacia y web) agrupan por `pedido_id` (`GrupoSolicitudesReposicion.agrupar`).
