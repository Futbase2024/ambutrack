import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../cubit/mi_cuadrante_agenda.dart';
import '../cubit/mi_cuadrante_jornada.dart';

/// Horas reales fichadas bajo el horario planificado:
/// "Real 06:58 – 15:12 · 8 h 14 min", o la entrada si el turno sigue abierto
class MiTurnoHorasReales extends StatelessWidget {
  const MiTurnoHorasReales({super.key, required this.fichaje, required this.finPrevisto});

  final FichajeTurno fichaje;
  final DateTime finPrevisto;

  static final DateFormat _hora = DateFormat('HH:mm');

  @override
  Widget build(BuildContext context) {
    final DateTime? salida = fichaje.salida;
    final Duration? duracion = fichaje.duracion;
    final bool abierto = salida == null;
    final bool sinSalida = abierto && DateTime.now().isAfter(finPrevisto);
    final Color color = sinSalida ? AppColors.warning : (abierto ? AppColors.info : AppColors.success);
    final String texto = abierto
        ? 'Entrada ${_hora.format(fichaje.entrada)} · ${sinSalida ? 'sin fichar salida' : 'en curso'}'
        : 'Real ${_hora.format(fichaje.entrada)} – ${_hora.format(salida)}'
            '${duracion == null ? '' : ' · ${formatoDuracion(duracion)}'}'
            '${fichaje.salidaDeclarada ? ' (salida declarada)' : ''}';
    return Row(
      children: <Widget>[
        Icon(abierto ? Icons.login_rounded : Icons.fact_check_outlined, size: 16, color: color),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            texto,
            style: AppTextStyles.bodySmall.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}
