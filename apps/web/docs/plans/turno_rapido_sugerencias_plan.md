# Turno rápido con sugerencias (formulario "Nuevo turno" + cuadrante)

> **Estado (07/12/2026)**: ✅ IMPLEMENTADO — `lib/features/turnos/domain/services/sugerencia_turno_calculator.dart` + `turno_form/turno_form_rapido.dart` y `turno_form_sugerencias.dart`.

## Objetivo
Poner un turno con el mínimo de clics, usando lo que la persona suele hacer.

## Sugerencias
- Historial: turnos activos y validados de los últimos 90 días, anteriores al día a planificar
  (`TurnosRepository.getByPersonal(id, desde:)`).
- Huella = tipo + horas + base + vehículo + dotación + función.
- Puntos por turno: 1 + 2 si coincide el día de la semana + 1 si es de los últimos 14 días.
- **Habitual** = huella con más puntos (empate → la más reciente).
- **Último turno** = el más reciente, solo si es distinto del habitual.
- Contrato: el asignado en la ficha del personal o, si no hay, el del turno sugerido.
- Vehículo ocupado: otro personal lo usa ese día en un horario solapado → se marca y se asigna sin vehículo.

Código: `domain/services/sugerencia_turno.dart`, `sugerencia_turno_calculator.dart`,
`data/services/sugerencia_turno_loader.dart`. Tests: `test/features/turnos/sugerencia_turno_calculator_test.dart`.

## Formulario (crear)
1. Sugerencias (tarjetas Habitual / Último) → la habitual se aplica sola al abrir.
2. Tipo de turno en chips, fecha y horas (+ duración y "termina el día siguiente").
3. Resumen de asignación (base, vehículo, función, contrato, dotación) con botón "Cambiar".
4. "Más opciones" plegado: selectores, plantilla y observaciones.
- Sin fecha fin (se calcula con `TurnoFechas`) ni estado (siempre activo).
- Sin historial → "Más opciones" desplegado.
- Contrato/función vacíos al guardar → se despliega y se valida.

Al editar se muestra todo desplegado, sin sugerencias y con el estado.

## Cuadrante
En celda vacía (hover): ⊕ abre el formulario · ⚡ crea directamente el turno habitual
(conflicto de vehículo → `showConflictoVehiculoDialog`; sin historial → formulario).
