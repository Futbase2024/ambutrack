# Calendario laboral por trabajador (web)

**Fecha**: 14/12/2026
**Objetivo**: ver, por cada trabajador, su calendario laboral del mes y del año: turnos, libranzas,
ausencias, vacaciones y festivos, con las horas fichadas frente a las planificadas, totales y PDF.

## Acceso

- Pantalla propia: **Personal → Calendario laboral** (`/personal/calendario-laboral`), con buscador de
  trabajador. Acepta `?persona=<id>` para abrirla ya filtrada.
- Botón **«Calendario»** en la ficha lateral de Personal → navega a la pantalla con `?persona=<id>`.
- Permisos: la ruta cuelga de `/personal`, la cubre el módulo Personal.

## Datos (sin cambios de BD)

| Dato | Fuente |
|------|--------|
| Turnos | `TurnosRepository.getByPersonal(id, desde: 1 ene)` (solo activos) |
| Fichajes | `RegistroHorarioRepository.getByPersonalIdAndDateRange` por trimestres (límite 1000 filas) |
| Ausencias y vacaciones | `IndisponibilidadPersonalLoader.cargarDePersonal` (aprobadas) |
| Festivos | `ExcepcionFestivoRepository.getByAnio` + los que se repiten cada año (tipo FESTIVO) |
| Saldos | `CuposAusenciaRepository.getSaldos(personalId, anio)` |

Cálculo por día con `JornadaCalculator` (control horario): mismas reglas de emparejado de fichajes,
noches en el día de inicio, incidencias (no fichó, sin salida…).

## Dominio (puro, testeado)

`features/personal/calendario_laboral/domain/calendario_laboral.dart`

- `DiaLaboral`: fecha, turnos, ausencia, festivo, planificado, fichado, estado, incidencias.
  `tipo` = ausencia / vacaciones / turno / libre (el festivo es un indicador aparte).
- `ResumenCalendario.de(dias)`: días con turno, libres, festivos trabajados, ausencias por motivo,
  días de vacaciones, horas planificadas, fichadas, diferencia, días con incidencias.

## UI

- Cabecera: trabajador (buscable), vista Mes/Año, navegación ‹ hoy ›, Imprimir PDF.
- Vista mes: rejilla L-D con turno (color de `TurnoVisual`), horario, horas fichadas ✓/⚠,
  ausencia/vacaciones como franja de color, festivo marcado.
- Vista año: 12 mini-meses con un color por día; clic en un mes → vista mes.
- Panel lateral: totales del periodo visible + saldos de vacaciones/ausencias del año + leyenda.

## PDF

- Año: A4 apaisado, 12 meses en rejilla con leyenda y totales.
- Mes: A4 apaisado, tabla día a día (turno, horario, fichado, diferencia, observación) + totales.
