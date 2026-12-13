import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';

/// Tarjeta de un turno: franja (color), horario y observaciones
class MiTurnoTarjeta extends StatelessWidget {
  const MiTurnoTarjeta({super.key, required this.turno, this.atenuado = false});

  final TurnoEntity turno;
  final bool atenuado;

  static Color colorDe(TipoTurno tipo) => switch (tipo) {
        TipoTurno.manana => AppColors.success,
        TipoTurno.tarde => AppColors.warning,
        TipoTurno.noche => AppColors.primary,
        TipoTurno.personalizado => AppColors.gray500,
      };

  @override
  Widget build(BuildContext context) {
    final Color color = atenuado ? AppColors.gray400 : colorDe(turno.tipoTurno);
    final String? observaciones = turno.observaciones?.trim();
    final bool variosDias = !_mismoDia(turno.fechaInicio, turno.fechaFin);
    return AppTarjeta(
      padding: const EdgeInsets.all(12),
      colorBorde: color.withValues(alpha: 0.35),
      child: Row(
        children: <Widget>[
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
            child: Icon(_iconoDe(turno.tipoTurno), color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(turno.tipoTurno.nombre, style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface)),
                const SizedBox(height: 2),
                Text(
                  '${turno.horaInicio} – ${turno.horaFin}${variosDias ? ' (termina al día siguiente)' : ''}',
                  style: AppTextStyles.body.copyWith(color: AppColors.onSurfaceMuted),
                ),
                if (observaciones != null && observaciones.isNotEmpty)
                  Text(
                    observaciones,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static bool _mismoDia(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  static IconData _iconoDe(TipoTurno tipo) => switch (tipo) {
        TipoTurno.manana => Icons.wb_sunny_outlined,
        TipoTurno.tarde => Icons.wb_twilight_outlined,
        TipoTurno.noche => Icons.nightlight_outlined,
        TipoTurno.personalizado => Icons.schedule_outlined,
      };
}
