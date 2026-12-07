# Incidencias de servicio del conductor (no localizado, no contesta…)

> **Estado (07/12/2026)**: ✅ IMPLEMENTADO — migración `supabase/migrations/20261204160000_incidencias_traslado.sql`, datasource `incidencias_traslado/` y bandeja web `/servicios/planificar/incidencias`.

Implementado el 04/12/2026.

## Flujo

1. **Conductor (móvil)**: en el detalle del traslado (estados enviado / recibido / en origen), botón
   **"Reportar incidencia"** → panel con mensajes predefinidos (1 toque) + nota opcional
   (obligatoria si el mensaje lo exige) + botones para llamar al paciente. Hora, GPS y usuario automáticos.
   Sin conexión se guarda en la cola offline y se envía sola (RPC idempotente por id de cliente).
2. **Coordinación (web)**: aviso emergente "Incidencia en servicio" → **Gestionar**. Bandeja en
   `/servicios/planificar/incidencias` (menú "Incidencias de Servicio") y banner en Planificar Servicios.
3. **Decisión**: esperar · continuar · reprogramar hora · desasignar · anular · no realizado
   (+ opción de aplicarlo también a la vuelta). Atómica en BD y con aviso push/in-app al conductor.
4. El conductor ve la respuesta en el detalle; puede cerrar con **"Paciente localizado"**.

5. **Editar** (04/12/2026): mientras no esté resuelta, el conductor puede cambiar el mensaje y/o la nota
   (botón "Editar" en la tarjeta). La versión anterior se guarda en `actualizaciones` (jsonb), la incidencia
   vuelve a `abierta` y coordinación recibe `incidencia_traslado_actualizada`
   (RPC `fn_actualizar_incidencia_traslado_conductor`, migración `20261204170000_incidencias_traslado_editar.sql`).

El conductor NUNCA cambia el estado del traslado con una incidencia: solo informa.

## Base de datos (`supabase/migrations/20261204160000_incidencias_traslado.sql`)

- `tmotivos_incidencia_traslado`: catálogo editable (web → bandeja → "Mensajes predefinidos").
- `traslados_incidencias`: una sin resolver por traslado (índice único parcial); historial de respuestas en `respuestas` (jsonb).
- RPC: `fn_reportar_incidencia_traslado`, `fn_cerrar_incidencia_traslado_conductor`, `fn_resolver_incidencia_traslado`.
- Tipos de notificación: `incidencia_traslado_reportada|respuesta|actualizada`.
- Desasignar desde una incidencia no genera el aviso duplicado `traslado_desadjudicado` (GUC `ambutrack.omitir_aviso_desadjudicado`).

## Código

- Core: `packages/ambutrack_core_datasource/lib/src/datasources/incidencias_traslado/`
- Móvil: `features/servicios/{domain,data}/repositories/incidencias_servicio_repository*.dart`,
  `presentation/cubit/incidencia_servicio_cubit.dart`, `presentation/widgets/incidencia/`
- Web: `features/trafico_diario/{domain,data}/repositories/incidencias_servicio_repository*.dart`,
  `presentation/cubit/incidencias_servicio_cubit.dart`, `presentation/pages/incidencias_servicio_page.dart`,
  `presentation/widgets/incidencias/`

## Pendiente / ideas

- Reaviso a coordinación si una incidencia sigue abierta X minutos.
- Incidencias en la ficha del servicio e informes de calidad.
- Badge por fila en la tabla de Planificar (ahora hay banner general).
