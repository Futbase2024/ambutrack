# Plan: Importar cuadrante mensual desde Excel (Google Sheets)

> Estado: **pendiente de aprobación**
> Fecha: 14/12/2026
> Origen: hoja "CUADRANTE" de Google Sheets que coordinación rellena cada mes (ejemplo: ENERO 2027)

---

## 1. Objetivo

Subir el Excel del mes (exportado de Google Sheets) y convertirlo en **turnos** y **ausencias** de EmerTrack,
con una vista previa para revisar antes de guardar. Así el conductor lo ve en "Mi cuadrante" del móvil y
se pueden calcular horas, cobertura y saldos de vacaciones.

Se descarta escanear la foto como vía principal: la hoja ya es digital y leer el archivo no tiene margen de
error. La foto con IA queda como fase opcional (sección 9).

---

## 2. Formato de la hoja

- Fila de título con mes y año: `ENERO 2027`.
- Fila de días de la semana (`V S D L M X J …`) y fila de número de día (`1 … 31`).
- Columna de número de trabajador y columna de nombre (`SOCIOS/TRABAJADORES`).
- Una celda por persona y día con un código. El color sobra: se lee solo el código.
- No aparecen todos los trabajadores, solo algunos. **A los que no salen en la hoja no se les toca nada.**
- Las filas totalmente negras o vacías (por ejemplo, fila 7) se ignoran.

### Códigos de turno

| Código | Inicio | Fin | Horas | tipoTurno |
|---|---|---|---|---|
| `M` | 07:00 | 15:00 | 8 | manana |
| `T` | 15:00 | 23:00 | 8 | tarde |
| `N` | 23:00 | 07:00 (+1) | 8 | noche |
| `6` | 23:00 | 06:00 (+1) | 7 | noche |
| `7` | 07:00 | 15:00 | 8 | manana |
| `8` | 08:00 | 15:00 | 7 | manana |
| `13` | 13:00 | 22:00 | 9 | personalizado |
| `22` | 22:00 | 07:00 (+1) | 9 | noche |
| `15` | 07:00 | 22:00 | 15 | personalizado |
| `M/T` | 07:00 | 22:00 | 15 | personalizado |
| `18` | 13:00 | 07:00 (+1) | 18 | personalizado |
| `24` | 07:00 | 07:00 (+1) | 24 | personalizado |

### Códigos de ausencia

| Código | Tipo de ausencia |
|---|---|
| `BJ` | Baja Médica |
| `V` | Vacaciones |
| `AP` / `APx` | Asuntos Propios |
| `2026`, `2027` | Vacaciones (ver pregunta abierta 2) |
| vacío | Libre (no se crea nada) |

Los días seguidos con la misma ausencia se agrupan en **un solo registro** (`fecha_inicio`–`fecha_fin`).

---

## 3. Los códigos se configuran, no se programan

- **Migración**: columna `codigo text` en `plantillas_turnos` y en `tipos_ausencia`, única por `empresa_id`
  (ignorando mayúsculas).
- Se dan de alta las plantillas que faltan (7, 8, 13, 22, 15, M/T, 18, 24, 6) con su código, y se asigna el
  código a las existentes (M, T, N) y a los tipos de ausencia (BJ, V, AP).
- En el formulario de plantilla de turno y de tipo de ausencia se añade el campo "Código en cuadrante".
- Si mañana aparece un código nuevo, se crea la plantilla desde la web, sin tocar código.

---

## 4. Dónde se guarda

- **Turnos → tabla `turnos`** (la que usan el cuadrante web y "Mi cuadrante" del móvil).
  `cuadrante_asignaciones` está vacía y no se usa.
  - `fechaInicio`/`fechaFin` con fecha y hora reales (los turnos que pasan de medianoche acaban al día siguiente).
  - `horaInicio`, `horaFin`, `tipoTurno`, `idPersonal`, `nombrePersonal`, `origen = 'cuadrante'`, `empresa_id`.
- **Ausencias → tabla `ausencias`** con `estado = 'aprobada'` (las ha puesto coordinación).
- **Nueva tabla `importaciones_cuadrante`**: id, empresa_id, mes, año, nombre del archivo, usuario, fecha,
  número de turnos y ausencias creados.
- **Columna `id_importacion`** en `turnos` y `ausencias` → permite **deshacer una importación** entera.
- **Nueva tabla `personal_alias_importacion`** (empresa_id, alias normalizado, id_personal): recuerda que
  "J.ANTONIO MARRERO" es tal ficha, para no volver a preguntarlo el mes siguiente.

Todo se graba en **una RPC transaccional** `fn_importar_cuadrante(p_empresa, p_mes, p_anio, p_payload jsonb)`,
siguiendo el patrón multiempresa (`p_empresa`) y con permiso solo para roles de coordinación y jefatura de personal.

---

## 5. Flujo en la web

**Cuadrante → botón "Importar mes"** abre un asistente en 4 pasos (`barrierDismissible: false`):

1. **Archivo**: elegir el `.xlsx` (`file_picker`), la pestaña (por defecto "CUADRANTE"); el mes y el año se
   detectan del título y se pueden corregir.
2. **Personas**: lista de nombres de la hoja con su ficha emparejada.
   - Emparejamiento: mayúsculas, sin tildes ni puntos, primero alias guardado, luego nombre exacto,
     luego aproximado (iniciales, "R." = apellido abreviado).
   - Los que no se emparejan se eligen con `AppSearchableDropdown` o se marcan como "Ignorar".
3. **Vista previa**: rejilla persona × día con los colores de AppColors por tipo de turno.
   - Celdas con código desconocido, en rojo, para asignarles una plantilla o ignorarlas.
   - Avisos (no bloquean): descanso menor de 12 h entre turnos, más de 24 h seguidas, solape con una
     ausencia ya existente, persona inactiva.
   - Resumen: N turnos, N ausencias, horas totales por persona.
4. **Confirmar**: diálogo de confirmación con el resumen → RPC → `showResultDialog`.

En el histórico de importaciones: **"Deshacer importación"** con `showConfirmationDialog`.

---

## 6. Qué pasa si la persona ya tiene turnos ese mes

Por defecto: **se sustituyen** los turnos `origen = 'cuadrante'` de esa persona en ese mes. No se tocan los
turnos `origen = 'app'` (los que el conductor abrió desde el móvil) ni las ausencias ya registradas.
La vista previa avisa: "Fulano ya tiene 18 turnos en enero, se sustituirán".

---

## 7. Estructura de código

```
packages/ambutrack_core_datasource/lib/src/datasources/importacion_cuadrante/
├── entities/ (importacion_cuadrante_entity, fila_importada_entity, celda_importada_entity)
├── models/
├── implementations/supabase_importacion_cuadrante_datasource.dart
├── importacion_cuadrante_contract.dart
└── importacion_cuadrante_factory.dart

apps/web/lib/features/cuadrante/importacion/
├── domain/
│   ├── repositories/importacion_cuadrante_repository.dart
│   └── services/
│       ├── cuadrante_excel_parser.dart       # Excel → filas y celdas (puro, sin Flutter)
│       ├── emparejador_personal.dart         # nombre → id_personal
│       └── traductor_codigos.dart            # celda → turno / ausencia / libre / desconocido
├── data/repositories/importacion_cuadrante_repository_impl.dart   # pass-through
└── presentation/
    ├── bloc/ (importacion_cuadrante_bloc + event + state, Freezed)
    └── widgets/ (dialog del asistente, un widget por paso, celda de vista previa)
```

- Paquete `excel` (ya está en pubspec, ^4.0.6).
- Parser, emparejador y traductor **con tests unitarios** usando una copia de la hoja de enero como fixture.
- Ningún archivo pasa de 400 líneas; widgets como clases, sin `_buildX()`.

---

## 8. Fases

| Fase | Contenido |
|---|---|
| F1 | Migración: `codigo` en plantillas y tipos de ausencia, tablas de importación y alias, `id_importacion`, RPC. Alta de las plantillas que faltan. |
| F2 | Parser + traductor + emparejador con tests contra la hoja real. |
| F3 | Asistente web (4 pasos) y vista previa. |
| F3b | Importación de la pestaña GUARDIAS (formato por confirmar con el Excel real). |
| F4 | Histórico de importaciones y "Deshacer". |
| F5 (opcional) | "Subir foto": edge function con IA que devuelve la misma estructura que el parser y alimenta la vista previa para corregirla. |

---

## 9. Decisiones (14/12/2026)

1. **Todos los turnos empiezan el día marcado.** `N` = 23:00 del día marcado → 07:00 del siguiente; `6` =
   23:00 del día marcado → 06:00 del siguiente; `22`, `18` y `24` también empiezan el día marcado.
   Lo confirma la propia hoja: los bloques `N 6 N N N` van de domingo a jueves y el viernes queda en blanco
   (saliente de la noche del jueves). La celda blanca tras las noches = **saliente**, no se crea nada.
2. **`2026` / `2027` = vacaciones descontadas del cupo de ese año.** Migración: columna
   `anio_imputacion int` en `ausencias` (null = año de la fecha). `fn_saldos_ausencia` debe usar
   `coalesce(anio_imputacion, extract(year from fecha_inicio))`. `V` sin año → año de la fecha.
3. **`AP` / `APx` = siempre Asuntos Propios.** Cualquier celda que empiece por `AP` se trata igual.
4. **La pestaña GUARDIAS también se importa.** Pendiente de ver su formato con el Excel real; se añade
   como paso propio del asistente (fase F3b).
5. **Vehículo/dotación se asignan aparte**, no en la importación.

## 10. Estado

- **F1 aplicada en BD (14/12/2026)**: `supabase/migrations/20261214120000_importacion_cuadrante.sql`.
  - RPCs `fn_importar_cuadrante(p_anio, p_mes, p_archivo, p_hoja, p_personal uuid[], p_turnos, p_ausencias, p_alias)`
    y `fn_deshacer_importacion_cuadrante(p_importacion_id)`; roles admin, jefe_personal, jefe_trafico, coordinador.
  - Sustitución y deshacer son lógicos (`activo = false` + `sustituido_por_importacion`), nunca se borra.
  - Solo se puede deshacer la última importación aplicada del mes (`secuencia`).
  - Probado en transacción revertida: horarios de noche/24h, saldo 2026 con `anio_imputacion`, sustitución,
    orden de deshacer y bloqueo sin rol. Auditoría multiempresa sin hallazgos.

- **F2 escrita (14/12/2026)** en `lib/features/cuadrante/importacion/domain/` (parser, traductor, emparejador,
  constructor de propuesta) con tests en `test/features/cuadrante/importacion/` sobre un Excel generado con la
  estructura de la foto. Falta validarla contra el .xlsx real.

## 11. Pendiente

- Recibir el `.xlsx` de enero 2027 con las pestañas CUADRANTE y GUARDIAS → fixture de tests y diseño de F3b.
