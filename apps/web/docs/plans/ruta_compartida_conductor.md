# Ruta compartida del conductor (varios pacientes a la vez)

> Fecha: 17/12/2026 · Estado: **propuesta, pendiente de aprobación**

## Objetivo

Cuando a un conductor se le asignan varios traslados que coinciden en el tiempo
(p. ej. 3 recogidas a domicilio con destino a hospitales), proponer el **orden de
paradas más lógico**: recoger a todos y dejarlos en su destino, con el mínimo
tiempo de conducción y respetando horas, plazas del vehículo y tiempo a bordo.

Ejemplo: SILVIA (Poblado de Varela → H. La Janda 11:30) y ANTONIO
(Barbate → H. La Janda 12:40) → si encaja, una sola ida al hospital.

## Datos disponibles (comprobado en BD 17/12)

| Dato | Dónde | Estado |
|------|-------|--------|
| Hora de recogida | `traslados.hora_programada` | ✅ (no hay "hora de cita") |
| Plazas sentado / camillas | `tvehiculos.capacidad_pasajeros`, `capacidad_camilla` | ✅ 87 de 112 vehículos |
| Requisitos paciente | `traslados.requiere_camilla`, `requiere_silla_ruedas`, `requiere_acompanante` | ✅ |
| Coordenadas domicilio | `pacientes.domicilio_latitud/longitud`, `recogida_latitud/longitud` | ⚠️ solo 1 de 6 pacientes |
| Coordenadas centros | `tcentros_hospitalarios.coordenadas_gps` | ⚠️ 26 de 32 |
| Geocodificación | `GeocodingService` (Nominatim, caché en memoria) | ✅ |
| Tiempos por carretera | `RoutingService` (OSRM público) | ✅ falta usar `/table` |

## Reglas del cálculo

Cada traslado genera 2 paradas: **recoger** y **dejar**. Un orden es válido si:

1. Cada paciente se recoge antes de dejarlo.
2. En ningún momento se superan las plazas del vehículo:
   camillas (`requiere_camilla`) ≤ `capacidad_camilla`; sentados
   (+ acompañante si `requiere_acompanante`) ≤ `capacidad_pasajeros`.
   Sin datos del vehículo → 1 camilla + 2 sentados (conservador).
3. **Sin margen de recogida ni máximo a bordo** (decidido 17/12): la hora
   programada no limita el orden; solo se muestra la hora estimada de cada
   parada como información.
4. Tiempo de parada (para las horas estimadas): 5 min al recoger, 5 min al
   dejar (camilla: 10), configurable en `empresas.configuracion.parametros`
   (`ruta_parada_min`).
5. Se pueden **mezclar idas y vueltas** en la misma ruta.
6. La ruta **sale de la última posición GPS** del vehículo/conductor.

Entre los órdenes válidos se elige el de **menor tiempo total**; a igualdad,
menor tiempo a bordo acumulado de los pacientes.

### Cambio 17/12 (tarde): la hora es la CITA en destino
- `hora_programada` = hora a la que el paciente debe estar en el destino.
- Se sale lo más tarde posible para que todos lleguen a su cita. Sin GPS la salida
  es libre (empieza en la recogida que convenga); con GPS de hoy no se sale antes de ahora.
- Margen de retraso **15 min**: un orden que lo supere se descarta; si ninguno cumple,
  se elige el que menos retrasa y se avisa. Tests: `optimizador_citas_test.dart`.

## Algoritmo

- **Matriz de tiempos**: una sola llamada OSRM `/table` con todas las paradas
  (+ posición/base del vehículo como salida).
- **≤ 5 traslados (10 paradas)**: búsqueda exhaustiva con poda (precedencia,
  plazas y ventanas cortan ramas) → orden **óptimo**, milisegundos.
- **> 5 traslados**: inserción + mejora local (2-opt respetando precedencia).
- Dart puro, sin Flutter: `lib/features/trafico_diario/presentation/planificacion/ruta_compartida/`
  (`parada_ruta.dart`, `matriz_tiempos.dart`, `optimizador_ruta_compartida.dart`).
- Si ningún orden cumple todo → devuelve el mejor con **avisos**
  ("ANTONIO se recogería 22 min tarde", "excede camillas").

## Fases

### F1 · Motor de cálculo (sin UI) — ✅ hecho 17/12 (sin commit)
`ruta_compartida/{ruta_compartida_modelos,optimizador_ruta_compartida,matriz_tiempos_osrm}.dart`
+ 10 tests en `test/unit/features/trafico_diario/ruta_compartida/`.

- Modelo de paradas, restricciones y optimizador.
- `RoutingService.matrizTiempos(puntos)` con OSRM `/table`.
- Tests unitarios (flutter_test): precedencia, plazas, ventanas, caso inviable.

### F2 · Coordenadas fiables — ✅ hecho 17/12 (migración aplicada en prod, código sin commit)
- Migración `supabase/migrations/20261217180000_ubicacion_domicilios_centros.sql`:
  `*_geo_fuente` (auto = sin revisar / manual = revisada) + triggers que borran
  el punto si cambia la dirección o la localidad.
- `UbicacionesDireccionDataSource` (core): única vía para escribir el punto; el
  update normal de paciente y centro ya no envía coordenadas.
- Minimapa `UbicacionMapaField` en las fichas de paciente y centro; el punto se
  guarda tras guardar la ficha (o se busca solo si falta o cambió la dirección).
- Corregido: editar un paciente borraba coordenadas, días de recogida,
  piso/puerta, centro y facultativo; editar un centro borraba coordenadas y especialidades.

- **Mejoras 17/12** (todo salvo IA y proveedor de pago):
  - `traslados.hora_cita` = *Hora en centro* del formulario (solo idas; trigger `trg_1_hora_cita`
    la copia de `hora_programada` y la sigue mientras sean iguales). Las vueltas no tienen cita.
  - `traslados.ruta_hora_estimada`: la RPC guarda la hora prevista de cada recogida.
  - Parámetros por empresa (Configuración → Parámetros): adelanto máx. (30), margen de retraso (15),
    parada (5) y parada con camilla (10) min, en `empresas.configuracion.parametros`.
  - En la ventana de ruta: elegir vehículo (y asignar al aplicar), quitar pacientes, reordenar
    arrastrando (recalcula sin volver a pedir tiempos; rechaza dejar antes de recoger), *Orden óptimo*.
  - Mapa: *Sugerir rutas* (`SugeridorRutas`: sin asignar, mismo destino u origen < 2 km, horas
    < 45 min, domicilios < 15 km, máx. 4) y *Rutas guardadas* (línea por conductor en el orden guardado).
  - Móvil F4: lista en orden de paradas + tarjeta "Siguiente parada" (hecho). Falta: Inicio
    "próximos servicios" en orden de ruta y cita/recogida estimada en el detalle del traslado.

Diseño original:
- Al calcular, geocodificar lo que falte y **guardarlo**
  (`pacientes.domicilio_latitud/longitud`, `tcentros_hospitalarios.coordenadas_gps`)
  para no repetir Nominatim (límite 1 petición/s).
- Si una dirección no se ubica: aviso y opción de fijar el punto en el mapa.

### F3 · Web: proponer y aceptar la ruta — ✅ hecho 17/12 (migración aplicada en prod, código sin commit)
- Botón **Ruta compartida** en el pie de la Jornada del conductor (≥ 2 traslados sin empezar).
- `ResolutorPuntosRuta`: punto guardado o búsqueda (1/s) que se guarda como "sin revisar".
- `CalculoRutaCompartida`: excluye traslados en curso, salida = GPS de < 3 h (si no, primera recogida),
  matriz OSRM, optimizador y trazado por carretera.
- `RutaCompartidaDialog`: resumen (min, ahorro, óptimo), avisos, paradas con hora estimada
  y programada, mapa numerado; **Aplicar orden** → RPC `fn_guardar_ruta_compartida`.
- Migración `20261217200000_traslados_orden_ruta_compartida.sql`:
  `traslados.ruta_orden_recogida/entrega` + RPC (SECURITY INVOKER, RLS de traslados).
- **Crear ruta desde el mapa** (17/12): botón *Crear ruta* en la vista Mapa de Planificar servicios;
  se pulsan 1–4 traslados sin empezar (número 1…4 en el marcador), *Calcular ruta* abre el mismo
  `RutaCompartidaDialog` (plazas del vehículo si todos son del mismo conductor; si no, 1 camilla + 2
  sentados; sale de la primera recogida). El asa *Asignar N* se arrastra al panel para asignarlos juntos.
  Archivos: `ruta_compartida/ruta_manual_barra.dart`, `planificar_mapa_marcador.dart`,
  `RutaCompartidaApertura.abrirSeleccion`.

- **Mejoras 17/12** (todo salvo IA y proveedor de pago):
  - `traslados.hora_cita` = *Hora en centro* del formulario (solo idas; trigger `trg_1_hora_cita`
    la copia de `hora_programada` y la sigue mientras sean iguales). Las vueltas no tienen cita.
  - `traslados.ruta_hora_estimada`: la RPC guarda la hora prevista de cada recogida.
  - Parámetros por empresa (Configuración → Parámetros): adelanto máx. (30), margen de retraso (15),
    parada (5) y parada con camilla (10) min, en `empresas.configuracion.parametros`.
  - En la ventana de ruta: elegir vehículo (y asignar al aplicar), quitar pacientes, reordenar
    arrastrando (recalcula sin volver a pedir tiempos; rechaza dejar antes de recoger), *Orden óptimo*.
  - Mapa: *Sugerir rutas* (`SugeridorRutas`: sin asignar, mismo destino u origen < 2 km, horas
    < 45 min, domicilios < 15 km, máx. 4) y *Rutas guardadas* (línea por conductor en el orden guardado).
  - Móvil F4: lista en orden de paradas + tarjeta "Siguiente parada" (hecho). Falta: Inicio
    "próximos servicios" en orden de ruta y cita/recogida estimada en el detalle del traslado.

Diseño original:
- En **Jornada del conductor**: botón **"Optimizar ruta compartida"**.
- Muestra: lista de paradas en orden (↑ recoger / ↓ dejar, hora estimada,
  pacientes a bordo), mapa con la ruta, km/min totales y **ahorro** frente a
  hacerlos uno a uno, avisos.
- **Aceptar** guarda el orden: nueva columna `traslados.orden_ruta int` +
  `hora_estimada_recogida time` (migración). Se puede reordenar a mano
  arrastrando (recalcula horas y avisos).
- También al marcar varios en la rejilla → "Asignar" → sugerencia de orden.

### F4 · Móvil: el conductor sigue las paradas
- Lista de servicios del día ordenada por `orden_ruta` cuando existe.
- Vista "Siguiente parada" (recoger X / dejar Y) con navegación.

## Pendiente de decidir

- [ ] Ventana de recogida (±15 min) y máx. a bordo (60 min): ¿valores correctos?
- [ ] ¿Desde dónde sale el vehículo? Base fija de la empresa o última posición GPS.
- [ ] Mezclar idas y vueltas en la misma ruta (dejar a uno en casa y recoger a otro): **sí** por defecto.
- [ ] OSRM público vale para pruebas; para producción: OSRM propio o Google Routes / Mapbox (de pago).
