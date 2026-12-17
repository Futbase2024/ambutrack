# Control de caducidades de farmacia (16/12/2026)

Sustituye la hoja en papel "Control caducidad farmacia" (medicamento, hasta 3 caducidades M/AA, total).

## Decisiones
- **D1 (usuario, opción a):** con varias caducidades, todo el total va a la más cercana; el resto de fechas se anota
  en `stock.observaciones` y en la línea de la revisión (`caducidades date[]`).
- **D2:** una revisión es un **recuento**: el stock del almacén de cada producto queda igual a lo contado. Si cambia la
  cantidad o las fechas, los lotes con número de lote se ponen a 0 y todo queda en la fila sin lote; un movimiento
  `ajuste` por producto con la diferencia. Sin cambios → no se toca el stock.
- **D3:** las filas de la hoja con el mismo producto (VENTOLIN 29 + 2) se suman al grabar y se juntan las fechas.
- **D4:** el pedido de lo que falta es un PDF (productos a cero + caducados/este mes), no hay tabla de pedidos a
  proveedor; al recibir se usa la Recepción de compra existente.

## Piezas
- BD (`supabase/migrations/20261216090000_control_farmacia.sql`, aplicada):
  `farmacia_control_productos` (hoja: sección/orden), `farmacia_revisiones`, `farmacia_revision_lineas`;
  RPC `fn_registrar_revision_farmacia`, `fn_farmacia_estado_control`, `fn_farmacia_quitar_de_control`;
  auxiliares `fn_farmacia_almacen`, `fn_farmacia_caducidades`. Solo admin y responsable_farmacia.
- Edge function `leer-control-farmacia` (desplegada): lee el PDF por páginas en paralelo y empareja cada fila con el
  catálogo `productos` (índice numérico en el prompt).
- Core: `control_farmacia/` (entity, models, contract, factory, Supabase).
- Web: `features/almacen/control_farmacia/` → página `/almacen/control-farmacia` (módulo `almacenControlFarmacia`,
  menú Almacén General): historial, detalle por secciones, KPIs, PDF hoja de control y hoja de pedido;
  diálogo de revisión (importar PDF o recuento manual, "Añadir producto").

## Pendiente
- Probar con el PDF real (`CONTROL_CADUCIDAD_FARMACIA_DIC26.pdf`).
- Quitar productos de la hoja desde la UI (la RPC existe).
- Revisión desde el móvil (farmacia) si se pide.
