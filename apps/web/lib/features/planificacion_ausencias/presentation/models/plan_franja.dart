import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/ausencias/presentation/widgets/gestion/ausencia_gestion_columns.dart';
import 'package:ambutrack_web/features/personal/domain/entities/personal_entity.dart';
import 'package:material_ui/material_ui.dart';

/// Etiqueta de las vacaciones en el Gantt y la leyenda
const String kPlanEtiquetaVacaciones = 'Vacaciones';

/// Periodo de vacaciones o ausencia de un trabajador, tal como se pinta en el Gantt.
///
/// Guarda la entidad original ([vacacion] o [ausencia]) para poder abrir su
/// diálogo de gestión o aprobarla desde la planificación.
class PlanFranja {
  const PlanFranja({
    required this.idPersonal,
    required this.inicio,
    required this.fin,
    required this.etiqueta,
    required this.color,
    required this.pendiente,
    this.vacacion,
    this.ausencia,
  });

  final String idPersonal;
  final DateTime inicio;
  final DateTime fin;
  final String etiqueta;
  final Color color;
  final bool pendiente;
  final VacacionesEntity? vacacion;
  final AusenciaEntity? ausencia;

  String get id => vacacion?.id ?? ausencia!.id;

  /// Días naturales del periodo (ambos extremos incluidos)
  int get dias => DateUtils.dateOnly(fin).difference(DateUtils.dateOnly(inicio)).inDays + 1;

  /// ¿Se solapa con el mes que empieza en [mes]?
  bool solapaMes(DateTime mes) {
    final DateTime primero = DateTime(mes.year, mes.month);
    final DateTime ultimo = DateTime(mes.year, mes.month + 1, 0);
    return !DateUtils.dateOnly(fin).isBefore(primero) && !DateUtils.dateOnly(inicio).isAfter(ultimo);
  }
}

/// Vacaciones vigentes (pendientes o aprobadas) como franjas
List<PlanFranja> franjasDeVacaciones(List<VacacionesEntity> vacaciones) {
  return <PlanFranja>[
    for (final VacacionesEntity v in vacaciones)
      if (v.activo && (_estadoVacacion(v) == 'pendiente' || _estadoVacacion(v) == 'aprobada'))
        PlanFranja(
          idPersonal: v.idPersonal,
          inicio: v.fechaInicio,
          fin: v.fechaFin,
          etiqueta: kPlanEtiquetaVacaciones,
          color: AppColors.primary,
          pendiente: _estadoVacacion(v) == 'pendiente',
          vacacion: v,
        ),
  ];
}

/// Ausencias vigentes (pendientes o aprobadas) como franjas, con el color de su tipo
List<PlanFranja> franjasDeAusencias(List<AusenciaEntity> ausencias, List<TipoAusenciaEntity> tipos) {
  final Map<String, TipoAusenciaEntity> porId = <String, TipoAusenciaEntity>{
    for (final TipoAusenciaEntity t in tipos) t.id: t,
  };
  return <PlanFranja>[
    for (final AusenciaEntity a in ausencias)
      if (a.activo && (a.estado == EstadoAusencia.pendiente || a.estado == EstadoAusencia.aprobada))
        PlanFranja(
          idPersonal: a.idPersonal,
          inicio: a.fechaInicio,
          fin: a.fechaFin,
          etiqueta: porId[a.idTipoAusencia]?.nombre ?? 'Ausencia',
          color: tipoAusenciaColor(porId[a.idTipoAusencia]),
          pendiente: a.estado == EstadoAusencia.pendiente,
          ausencia: a,
        ),
  ];
}

String _estadoVacacion(VacacionesEntity v) => v.estado.toLowerCase();

/// "JIMÉNEZ RAMOS, DAVID" (o "Desconocido" si no está en la plantilla cargada)
String planNombre(Map<String, PersonalEntity> personal, String idPersonal) {
  final PersonalEntity? p = personal[idPersonal];
  if (p == null) {
    return 'Desconocido';
  }
  final String apellidos = p.apellidos.trim();
  return (apellidos.isEmpty ? p.nombre : '$apellidos, ${p.nombre}').trim().toUpperCase();
}
