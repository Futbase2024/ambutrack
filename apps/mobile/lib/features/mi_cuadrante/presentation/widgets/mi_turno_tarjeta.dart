import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../cubit/mi_cuadrante_agenda.dart';

/// Tarjeta de un turno: franja de color, tipo, horario, duración y notas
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

  static IconData iconoDe(TipoTurno tipo) => switch (tipo) {
        TipoTurno.manana => Icons.wb_sunny_outlined,
        TipoTurno.tarde => Icons.wb_twilight_outlined,
        TipoTurno.noche => Icons.nightlight_outlined,
        TipoTurno.personalizado => Icons.schedule_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final Color color = atenuado ? AppColors.gray400 : colorDe(turno.tipoTurno);
    return Opacity(
      opacity: atenuado ? 0.7 : 1,
      child: AppTarjeta(
        padding: EdgeInsets.zero,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Container(width: 4, color: color),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  child: _Detalle(turno: turno, color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Detalle extends StatelessWidget {
  const _Detalle({required this.turno, required this.color});

  final TurnoEntity turno;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final String? observaciones = turno.observaciones?.trim();
    final bool cruzaDia = turno.finReal.day != turno.inicioReal.day;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Icon(MiTurnoTarjeta.iconoDe(turno.tipoTurno), size: 18, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                turno.tipoTurno.nombre,
                style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface),
              ),
            ),
            _ChipDuracion(texto: formatoDuracion(duracionTurno(turno)), color: color),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: <Widget>[
            const Icon(Icons.schedule, size: 16, color: AppColors.onSurfaceMuted),
            const SizedBox(width: 6),
            Text(
              '${turno.horaInicio} – ${turno.horaFin}${cruzaDia ? '  (+1 día)' : ''}',
              style: AppTextStyles.body.copyWith(
                color: AppColors.gray700,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        if (turno.pendienteValidacion) ...<Widget>[
          const SizedBox(height: 8),
          const _AvisoPendiente(),
        ],
        if (observaciones != null && observaciones.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8),
          Text(
            observaciones,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
          ),
        ],
      ],
    );
  }
}

class _ChipDuracion extends StatelessWidget {
  const _ChipDuracion({required this.texto, required this.color});

  final String texto;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(texto, style: AppTextStyles.caption.copyWith(color: color, fontWeight: FontWeight.w700)),
    );
  }
}

class _AvisoPendiente extends StatelessWidget {
  const _AvisoPendiente();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        const Icon(Icons.hourglass_top_rounded, size: 14, color: AppColors.warning),
        const SizedBox(width: 4),
        Text(
          'Pendiente de validar por coordinación',
          style: AppTextStyles.caption.copyWith(color: AppColors.warning, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
