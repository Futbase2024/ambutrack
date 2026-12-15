import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/ausencias/presentation/widgets/gestion/ausencia_gestion_columns.dart';
import 'package:ambutrack_web/features/personal/domain/situacion_personal.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

final DateFormat _diaMes = DateFormat('dd/MM');

/// Color de la situación: verde disponible, gris inactivo, naranja pendiente
/// y, si está ausente, el color configurado para el motivo de ausencia
Color situacionPersonalColor(SituacionPersonal s) {
  switch (s.tipo) {
    case TipoSituacion.disponible:
      return AppColors.success;
    case TipoSituacion.inactivo:
      return AppColors.gray400;
    case TipoSituacion.pendiente:
      return AppColors.warning;
    case TipoSituacion.ausente:
      return tipoAusenciaColor(s.tipoAusencia);
  }
}

/// Texto de la situación con la fecha de fin si es una ausencia ("Baja Médica · hasta 20/12")
String situacionPersonalTexto(SituacionPersonal s) {
  final DateTime? hasta = s.hasta;
  if (!s.esAusencia || hasta == null) {
    return s.etiqueta;
  }
  if (s.ausencia?.finIndefinido ?? false) {
    return '${s.etiqueta} · hasta el alta';
  }
  return '${s.etiqueta} · hasta ${_diaMes.format(hasta)}';
}

/// Indicador de la situación de hoy (disponible, de baja, de vacaciones, inactivo…)
class PersonalSituacionDot extends StatelessWidget {
  const PersonalSituacionDot({required this.situacion, super.key});

  final SituacionPersonal situacion;

  @override
  Widget build(BuildContext context) {
    final String texto = situacionPersonalTexto(situacion);
    return Tooltip(
      message: texto,
      child: GestionDotLabel(label: texto, color: situacionPersonalColor(situacion)),
    );
  }
}
