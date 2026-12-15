import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/personal/control_horario/domain/jornada_entities.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/comun/jornada_chips.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/comun/jornada_formato.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/jornadas/jornadas_columns.dart';
import 'package:ambutrack_web/features/personal/presentation/widgets/gestion/common/personal_gestion_common.dart';
import 'package:material_ui/material_ui.dart';

String _nombre(ResumenPersona r) => r.personal.nombreCompleto.toUpperCase();

GestionColumn<ResumenPersona> _horas(String label, Duration Function(ResumenPersona) f, {Color? color}) {
  return GestionColumn<ResumenPersona>(
    label: label,
    width: 90,
    alignment: Alignment.centerRight,
    sortValue: (ResumenPersona r) => f(r).inMinutes,
    exportValue: (ResumenPersona r) => JornadaFormato.duracion(f(r)),
    cell: (ResumenPersona r) =>
        JornadaCellText(f(r) == Duration.zero ? JornadaFormato.vacio : JornadaFormato.duracion(f(r)), color: color),
  );
}

GestionColumn<ResumenPersona> _numero(String label, int Function(ResumenPersona) f) {
  return GestionColumn<ResumenPersona>(
    label: label,
    width: 85,
    alignment: Alignment.centerRight,
    sortValue: f,
    cell: (ResumenPersona r) => JornadaCellText(f(r) == 0 ? JornadaFormato.vacio : '${f(r)}'),
  );
}

/// Columnas del resumen mensual por persona
final List<GestionColumn<ResumenPersona>> resumenColumns = <GestionColumn<ResumenPersona>>[
  GestionColumn<ResumenPersona>(
    label: 'Persona',
    flex: 3,
    filterValue: (ResumenPersona r) => gestionFiltroTexto(_nombre(r)),
    sortValue: _nombre,
    cell: (ResumenPersona r) => JornadaCellText(_nombre(r), bold: true),
  ),
  _numero('Días trab.', (ResumenPersona r) => r.diasTrabajados),
  _horas('Planificado', (ResumenPersona r) => r.planificado),
  _horas('Trabajado', (ResumenPersona r) => r.trabajado),
  _horas('Extra', (ResumenPersona r) => r.extra, color: AppColors.info),
  _horas('Déficit', (ResumenPersona r) => r.deficit, color: AppColors.error),
  _numero('Ausencias', (ResumenPersona r) => r.diasAusencia),
  _numero('Vacaciones', (ResumenPersona r) => r.diasVacaciones),
  GestionColumn<ResumenPersona>(
    label: 'Puntualidad',
    width: 100,
    alignment: Alignment.centerRight,
    sortValue: (ResumenPersona r) => r.puntualidad,
    exportValue: (ResumenPersona r) => '${r.puntualidad}%',
    cell: (ResumenPersona r) => JornadaCellText(
      '${r.puntualidad}%',
      color: r.puntualidad >= 95 ? AppColors.success : (r.puntualidad >= 80 ? AppColors.warning : AppColors.error),
    ),
  ),
  GestionColumn<ResumenPersona>(
    label: 'Incidencias',
    width: 110,
    sortValue: (ResumenPersona r) => r.incidenciasPendientes,
    exportValue: (ResumenPersona r) => r.incidenciasPendientes,
    cell: (ResumenPersona r) => r.incidenciasPendientes == 0
        ? const JornadaCellText(JornadaFormato.vacio)
        : JornadaBadge(
            texto: '${r.incidenciasPendientes} pend.',
            color: AppColors.error,
            icono: Icons.warning_amber_rounded,
          ),
  ),
];
