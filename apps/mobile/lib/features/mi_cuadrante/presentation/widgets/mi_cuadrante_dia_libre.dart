import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import 'mi_turno_tarjeta.dart';

/// Día sin turno. Por prioridad: ausencia aprobada (baja, vacaciones...),
/// solicitud pendiente de aprobar, festivo o descanso
class MiCuadranteDiaLibre extends StatelessWidget {
  const MiCuadranteDiaLibre({super.key, required this.esHoy, this.motivo, this.pendiente, this.festivo});

  final bool esHoy;

  /// Ausencia aprobada
  final String? motivo;

  /// Solicitud de ausencia o vacaciones sin aprobar
  final String? pendiente;

  /// Nombre del festivo
  final String? festivo;

  @override
  Widget build(BuildContext context) {
    if (motivo case final String m) {
      return _Caja(
        icono: iconoAusencia(m),
        texto: esHoy ? 'Hoy no trabajas · $m' : m,
        color: MiTurnoTarjeta.colorAusencia,
        resaltada: true,
      );
    }
    if (pendiente case final String p) {
      return _Caja(
        icono: Icons.hourglass_top_rounded,
        texto: '$p · pendiente de aprobar',
        color: AppColors.warning,
        resaltada: true,
      );
    }
    if (festivo case final String f) {
      return _Caja(icono: Icons.celebration_outlined, texto: 'Festivo · $f', color: AppColors.error);
    }
    return _Caja(
      icono: Icons.weekend_outlined,
      texto: esHoy ? 'Hoy libras' : 'Descanso',
      color: AppColors.onSurfaceMuted,
    );
  }

  static IconData iconoAusencia(String motivo) {
    final String m = motivo.toLowerCase();
    if (m.contains('vacacion')) {
      return Icons.beach_access_outlined;
    }
    if (m.contains('baja') || m.contains('enfermedad') || m.contains('médic') || m.contains('medic')) {
      return Icons.local_hospital_outlined;
    }
    return Icons.event_busy_outlined;
  }
}

class _Caja extends StatelessWidget {
  const _Caja({required this.icono, required this.texto, required this.color, this.resaltada = false});

  final IconData icono;
  final String texto;
  final Color color;

  /// Ausencias y solicitudes: fondo y borde del color; si no, fondo neutro
  final bool resaltada;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: resaltada ? color.withValues(alpha: 0.08) : AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(12),
        border: resaltada ? Border.all(color: color.withValues(alpha: 0.25)) : null,
      ),
      child: Row(
        children: <Widget>[
          Icon(icono, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              texto,
              style: AppTextStyles.bodySmall.copyWith(
                color: resaltada ? color : AppColors.onSurfaceMuted,
                fontWeight: resaltada ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
