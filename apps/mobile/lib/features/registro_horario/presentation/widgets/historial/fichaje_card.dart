import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';
import 'fichaje_card_detalles.dart';

/// Tarjeta de un fichaje (entrada/salida) del historial
class FichajeCard extends StatelessWidget {
  const FichajeCard({required this.registro, super.key});

  final RegistroHorarioEntity registro;

  @override
  Widget build(BuildContext context) {
    final esEntrada = registro.tipo.toLowerCase() == 'entrada';
    final color = esEntrada ? AppColors.success : AppColors.error;
    final backgroundColor = color.withValues(alpha: 0.08);
    final observaciones = registro.observaciones;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
        border: Border.all(color: color.withValues(alpha: 0.15), width: 1.5),
        boxShadow: <BoxShadow>[
          BoxShadow(color: color.withValues(alpha: 0.08), blurRadius: 6, offset: const Offset(0, 2)),
        ],
      ),
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Icono tipo de fichaje
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[backgroundColor, color.withValues(alpha: 0.15)],
              ),
              borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
            ),
            child: Icon(
              esEntrada ? Icons.login_rounded : Icons.logout_rounded,
              color: color,
              size: AppSizes.iconMedium,
            ),
          ),
          const SizedBox(width: 12),
          // Información del fichaje
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _BadgeTipo(texto: esEntrada ? 'ENTRADA' : 'SALIDA', color: color),
                const SizedBox(height: 10),
                _FechaHora(fechaHora: registro.fechaHora),
                if (registro.latitud != null && registro.longitud != null) ...<Widget>[
                  const SizedBox(height: AppSizes.spacingSmall),
                  FichajeUbicacionGps(
                    latitud: registro.latitud!,
                    longitud: registro.longitud!,
                    precisionGps: registro.precisionGps,
                  ),
                ],
                if (observaciones != null && observaciones.isNotEmpty) ...<Widget>[
                  const SizedBox(height: AppSizes.spacingSmall),
                  FichajeObservaciones(texto: observaciones),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Badge ajustado al texto con el tipo de fichaje
class _BadgeTipo extends StatelessWidget {
  const _BadgeTipo({required this.texto, required this.color});

  final String texto;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
      ),
      child: Text(texto, style: AppTextStyles.overline.copyWith(color: color, letterSpacing: 0.6)),
    );
  }
}

class _FechaHora extends StatelessWidget {
  const _FechaHora({required this.fechaHora});

  final DateTime fechaHora;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        const Icon(Icons.calendar_today_rounded, size: 13, color: AppColors.gray600),
        const SizedBox(width: 5),
        Text(
          DateFormat('dd/MM/yyyy').format(fechaHora),
          style: AppTextStyles.caption.copyWith(color: AppColors.gray700),
        ),
        const SizedBox(width: 10),
        const Icon(Icons.access_time_rounded, size: 13, color: AppColors.gray600),
        const SizedBox(width: 5),
        Text(
          DateFormat('HH:mm:ss').format(fechaHora),
          style: AppTextStyles.caption.copyWith(color: AppColors.gray800, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}
