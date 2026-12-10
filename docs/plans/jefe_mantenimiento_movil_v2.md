# Jefe de Mantenimiento · móvil v2 (diseño Stitch)

> Estado: implementado 10/12/2026 (sin commit). Migración aplicada y probada en remoto. Ver "5. Estado".
> Diseños: `apps/mobile/docs/design/stitch/Jefe Mantenimiento/` (7 pantallas).
> Base: v1 en `apps/mobile/lib/features/jefe_mantenimiento/` (ver `perfiles_jefaturas_y_multirol.md`).

## 1. Base de datos

Migración `supabase/migrations/20261210150000_jefe_mantenimiento_movil_v2.sql`:

| Cambio | Para qué |
|---|---|
| `no_disponible_desde/hasta`, `aviso_trafico_at` en `tmantenimientos` y `titv_revisiones` | Franja de indisponibilidad y marca "Jefe de tráfico avisado" |
| `fn_jm_programar_cita(...)` | Crea la cita: revisión → `tmantenimientos` (completo), reparación → `tmantenimientos` (especial), ITV → `titv_revisiones` (pendiente). Si se pide, avisa a los usuarios con rol `jefe_trafico` (`tnotificaciones`, tipo `alerta`) |
| `fn_jm_agenda(desde, hasta)` | Calendario unificado de mantenimientos programados o en curso y de ITV pendientes |
| `fn_jm_historial_incidencia(id)` | Línea de tiempo de estados a partir de `audit_log`, que solo puede leer el admin; por eso va en una función con privilegios elevados (security definer) |

Todas las funciones exigen el rol `admin` o `jefe_mantenimiento` (`fn_jm_exigir_rol`) y filtran por empresa.

Sin migración (los datos ya existen y son legibles):
- Coste de la incidencia: `incidencias_vehiculos.costo_reparacion` (`costoReparacion` en la entidad).
- Movimientos del almacén: `movimientos_stock` (select abierto + p_empresa).
- Último checklist y fallos: `checklists_vehiculo` + `items_checklist_vehiculo` (`resultado = 'ausente'`).
- Historial de mantenimiento: `tmantenimientos` completados (km y `costo_total`).
- Equipamiento: `tequipamiento_vehiculo` (equipos con número de serie) más el resumen de dotación de `v_stock_vehiculo_estado`.
- Talleres para el selector: `ttalleres`.

## 2. Móvil: cambios por pantalla

| Pantalla | Cambios |
|---|---|
| Inicio | Cabecera "Buenos días/tardes, NOMBRE" + fecha larga + botón Planificar; 4 KPIs en una fila; Urgente con icono por tipo y "Hace X h"; vencimientos con "N días"; material con badges "Stock bajo" / "Caduca pronto" |
| Incidencias | Contador "N abiertas"; segmentos Abiertas / En taller / Resueltas; tarjeta con NOMBRE de quien reporta, fecha relativa, prioridad y "Ver detalle" |
| Detalle incidencia | Cabecera #INC con prioridad; línea de tiempo (RPC); "Cambiar estado" en panel inferior; "Marcar vehículo no operativo"; bloque de cierre: solución + coste (€) → "Guardar cierre". Se mantiene la regla de no cerrar las propias |
| Flota | Contador de unidades; botón Planificar; buscador; filtros Todos / Operativo / En taller / De baja; km en la tarjeta |
| Ficha vehículo | Cabecera con el estado; tipo, km y base; último checklist con fallos; ITV y documentación con badge ("Al día", "En N días", "Vencida"); equipamiento; historial de mantenimiento |
| Almacén | Selector de almacén; tarjetas de lote con "Transferir a vehículo"; registro de movimientos; panel de transferencia (vehículo, lote y cantidad) |
| Planificar (nueva) | Ruta `/jefe-mantenimiento/planificar` (pantalla completa); calendario mensual con puntos Revisión/ITV; agenda del día; "Programar" → panel con vehículo, tipo, fecha, hora de inicio y fin, taller y casilla "Avisar al jefe de tráfico" |

## 3. Código (nuevos y modificados)

- Repositorios: `JmPlanificacionRepository` (agenda, programar y talleres; datasource core `mantenimiento`/`itv_revisiones` o RPC); se amplían `JmFlotaRepository` (checklist, equipamiento, historial), `JmAlmacenRepository` (movimientos) y `JmIncidenciasRepository` (historial).
- Cubits: `JmPlanificarCubit` (nuevo); se amplían `JmVehiculoDetalleCubit`, `JmAlmacenCubit`, `JmIncidenciaDetalleCubit` y `JmFlotaCubit` (búsqueda y filtro).
- Widgets en archivos pequeños (≤300 líneas): `jm_calendario_mes.dart`, `jm_agenda_dia.dart`, `jm_programar_sheet.dart`, `jm_linea_tiempo.dart`, `jm_estado_sheet.dart`, `jm_cierre_card.dart`, `jm_ficha_secciones.dart`, `jm_movimientos_lista.dart`.
- Todo con `AppColors`, `SafeArea` en las páginas y los paneles, y diálogos profesionales para los resultados.

## 4. Orden

1. Aplicar la migración (con OK del usuario) y probar las RPC con SQL.
2. Repositorios y cubits.
3. Pantallas: Planificar → Detalle incidencia → Ficha → Flota → Incidencias → Almacén → Inicio.
4. `flutter analyze` (con autorización) → 0 warnings.

## 5. Estado (10/12/2026)

- BD: migración aplicada (+ corrección `km_vehiculo`/`costo_total` en `fn_jm_programar_cita`). Probado: cita con aviso
  (1 notificación al jefe de tráfico), ITV sin aviso, agenda, conductor bloqueado.
- Core: datasource `jefatura_mantenimiento` (agenda, programar cita, historial de incidencia, movimientos de almacén).
  Los movimientos se leen directamente de `movimientos_stock` con FK explícita
  (`tvehiculos!movimientos_stock_vehiculo_id_fkey`): la tabla tiene dos FK a `tvehiculos`.
- Móvil: las 7 pantallas adaptadas. Planificar en `/jefe-mantenimiento/flota/planificar`.
- Decisiones: sin selector de almacén (solo hay uno: Base Central); "Base asignada" → ubicación actual (no hay campo
  de base en el vehículo); equipamiento = resumen de dotación con elementos que faltan/caducan.
- Corregido: `StockDataSource.getHistorialMovimientos` (módulo `stock`) fallaba contra la tabla real (embebido
  ambiguo de `tvehiculos` y el modelo esperaba `tipo_movimiento`; la columna es `tipo`). Ahora usa FK explícita,
  `MovimientoStockSupabaseModel.fromFila` y solo devuelve movimientos con vehículo. El `toJson` del modelo sigue
  escribiendo `tipo_movimiento` (no se usa para insertar; corregir con build_runner si algún día se usa).
