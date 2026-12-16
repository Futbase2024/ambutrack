# Transferencia de material sanitario almacén → vehículo (asistentes)

**Fecha**: 10/12/2026 · **Estado**: implementado (web), sin cambios de BD

## Objetivo
Sustituir el diálogo plano de transferencia (vehículo elegido por texto con `orElse: first`, espera fija de 500 ms
a VehiculosBloc) por dos asistentes guiados, con FEFO visible y albarán imprimible.

## 1. Transferir lote (botón "Transferir", requiere línea seleccionada)
1. **Material**: lotes válidos del producto en ese almacén ordenados FEFO; el primero lleva "Recomendado";
   caducidad en color (rojo < 30 días, ámbar < 90) y cantidad con stepper.
2. **Destino**: tarjetas de vehículos activos con "Tiene X de Y", "Faltan N"/"Completo", barra de progreso,
   aviso de caducidad y "se añadirá como extra" si no lo lleva en dotación. Filtros: todos / les falta / lo llevan.
   Al elegir, propone `min(faltan, disponible)`.
3. **Confirmar**: resumen Almacén → vehículo, motivo predefinido (o texto libre), motivo fuera de FEFO solo si
   el lote no es el primero (el RPC lo exige igualmente), casilla "Generar albarán".

## 2. Reponer vehículo (botón "Reponer vehículo", siempre activo)
1. **Vehículo**: búsqueda entre vehículos activos.
2. **Material**: líneas incompletas de la dotación (`v_stock_vehiculo_estado`, sin excluidas ni documentos)
   con tiene/pide, faltan, primer lote FEFO y cantidad editable; las que no tienen stock aparecen desactivadas.
3. **Confirmar**: cada línea se reparte automáticamente entre lotes FEFO (sin motivo FEFO).

## Ejecución y resultado
- `TransferenciaVehiculoCubit.ejecutar` llama a `fn_transferir_lote_a_vehiculo` lote a lote; si uno falla,
  sigue con el resto y muestra el resultado por línea.
- Albarán PDF `AT-yyyyMMdd-HHmm-MATRICULA` con producto, lote, caducidad, cantidad y firmas (solo lo correcto).
- Al cerrar se recarga `StockBloc`.

## Archivos
- Core: `getLineasPorProducto(productoId)` en el datasource de equipamiento de vehículo.
- Web: `features/almacen/presentation/cubit/transferencia/` y `widgets/transferencia/`.
- Cubit registrado a mano en `initializeDependencies()`.
- Eliminados `stock_transferencia_form_dialog.dart` y `form/stock_transferencia_form_body.dart`;
  la página del almacén ya no crea `VehiculosBloc`.

## 3. Mover desde vehículo (16/12/2026)
Botón "Mover desde vehículo" en Almacén → Stock (web) y "Pasar a otro vehículo" / "Devolver al almacén"
con cantidad en la hoja de lotes del responsable de farmacia (móvil).

1. **Origen**: vehículo activo del que sale el material.
2. **Material**: lotes con unidades del vehículo (`getLotesVehiculo`), cantidad por lote; los caducados no se mueven
   (hay que darlos de baja).
3. **Destino**: otro vehículo (entra en su línea de plantilla o como extra) o un almacén físico.
4. **Confirmar**: motivo predefinido y albarán `TV-…` (vehículo → vehículo) o `DV-…` (devolución).

BD: `fn_transferir_entre_vehiculos(p_lote_id, p_vehiculo_destino_id, p_cantidad, p_motivo)` (migración
`20261216101000_transferir_entre_vehiculos.sql`): conserva lote y caducidad, rechaza caducados y el mismo vehículo,
deja dos movimientos `transferencia` (salida y entrada) con la misma `referencia`. Permisos: `fn_sv_exigir_almacen`
(admin, responsable_farmacia, técnico). La devolución usa la RPC ya existente `fn_devolver_a_almacen`.
