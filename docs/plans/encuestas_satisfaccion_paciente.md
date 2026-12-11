# Encuestas de satisfacción del paciente (auditoría 3.6)

**Estado:** ✅ Hecho — 11/12/2026 (pendiente de commit y de publicar móvil/web)

## Decisiones

- **D1 — Recogida en el móvil.** La tripulación pregunta al paciente o acompañante al final del traslado:
  puntualidad, trato, confort del viaje y limpieza del vehículo (1–5), valoración global (1–5), "¿nos
  recomendaría?" (0–10, para el NPS), comentario opcional y quién responde (`paciente` | `acompanante`).
  "No quiere responder" guarda una fila con `rechazada = true` y sin puntuaciones.
- **D2 — Una encuesta por traslado** (índice único). Solo con el traslado `finalizado` y por su tripulación
  (`id_conductor` o `personal_asignado` = `fn_mi_personal_id()`) o por admin / jefe de tráfico / coordinador.
- **D3 — Escritura solo por RPC** `fn_registrar_encuesta_satisfaccion` (SECURITY DEFINER). Informe con
  `fn_informe_satisfaccion(p_desde, p_hasta)`: resumen, desglose por mes y por vehículo, últimos 30 comentarios.
- **Lectura de la tabla:** dentro de la empresa (`p_empresa`), y además solo gestión (admin, jefe de tráfico,
  coordinador) ve todas; la tripulación ve las de sus traslados. Así un conductor no lee los comentarios de otros.
- **Informe solo para** admin, jefe de tráfico y coordinador (los roles con el módulo `reportesSatisfaccion`).
- **Periodo** por fecha del servicio (`traslados.fecha`, copiada en `fecha_servicio`). La tasa de respuesta es
  encuestas respondidas / traslados finalizados del periodo. NPS = % promotores (9–10) − % detractores (0–6),
  sobre las respondidas.
- **Vehículo** se copia del traslado al registrar (`vehiculo_id`), para que el informe por vehículo no cambie si
  luego se reasigna el traslado.
- **Web:** se reutiliza el marco de informes existente (`InformeBloc` + `InformeScaffold`), que ya trae periodo,
  Actualizar e Imprimir (PDF de la tabla). Por eso es un BLoC derivado de `InformeBloc` y no un cubit. Filtro
  inicial: los tres últimos meses naturales. El desglose (mes / vehículo) es un filtro extra que recalcula sin
  volver a consultar.
- **Sin cola offline** en el móvil: si no hay cobertura se muestra el error y se puede repetir más tarde desde el
  detalle (la tarjeta sigue mostrando "Valorar el servicio").

## Piezas

| Capa | Archivo |
|---|---|
| BD | `supabase/migrations/20261211180000_encuestas_satisfaccion.sql` |
| Core | `packages/ambutrack_core_datasource/lib/src/datasources/encuestas_satisfaccion/` |
| Móvil | `apps/mobile/lib/features/encuesta_satisfaccion/` + tarjeta en `traslado_detalle_page.dart` + ruta `/servicios/:id/encuesta` |
| Web | `apps/web/lib/features/informes/` (`satisfaccion_paciente_page.dart`, `satisfaccion_informe_bloc.dart`, repositorio) |

## Verificación

- Pruebas SQL en transacción (sin dejar datos): registro por la tripulación, duplicada (23505), traslado no
  finalizado, usuario fuera de la tripulación (42501), puntuación fuera de rango, faltan puntuaciones, "no quiere
  responder", insert directo denegado, lectura de la tripulación, informe denegado a técnico, informe de admin y
  periodo inválido. `fn_auditar_multiempresa()` sin hallazgos.
- Tests de cubits en `apps/mobile/test/features/encuesta_satisfaccion/`.

## Pendiente / ideas

- Gráfico de evolución mensual del NPS en la web.
- Recordatorio en el móvil al finalizar el traslado (ahora se accede desde el detalle).
