import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../lista/tramite_item.dart';

/// Resumen de la solicitud: días (laborables o naturales), periodo y saldo tras solicitarla
///
/// Si la solicitud supera el saldo se muestra en ámbar (se avisa, no se bloquea).
class SaldoSolicitudResumen extends StatelessWidget {
  const SaldoSolicitudResumen({
    super.key,
    required this.dias,
    required this.inicio,
    required this.fin,
    required this.saldo,
    required this.computo,
  });

  final int dias;

  /// Cómo se cuentan los días del motivo
  final ComputoDias computo;
  final DateTime inicio;
  final DateTime fin;

  /// `null` si el motivo no tiene cupo anual
  final SaldoAusenciaEntity? saldo;

  @override
  Widget build(BuildContext context) {
    final SaldoAusenciaEntity? s = saldo;
    final int? restante = s == null ? null : s.diasDisponibles - dias;
    final bool excede = restante != null && restante < 0;
    final Color color = excede ? AppColors.warning : AppColors.primary;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: excede ? AppColors.warning.withValues(alpha: 0.08) : AppColors.primarySoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: _Periodo(dias: dias, computo: computo, inicio: inicio, fin: fin, color: color),
              ),
              if (s != null && restante != null) _Saldo(restante: restante, total: s.diasTotales, color: color),
            ],
          ),
          if (excede) ...<Widget>[
            const SizedBox(height: 10),
            Text(
              'Superas tu saldo en ${-restante} ${-restante == 1 ? 'día' : 'días'}. '
              'Puedes enviarla igualmente; tu responsable decidirá.',
              style: AppTextStyles.caption.copyWith(color: AppColors.onSurface, height: 1.4),
            ),
          ],
        ],
      ),
    );
  }
}

class _Periodo extends StatelessWidget {
  const _Periodo({
    required this.dias,
    required this.computo,
    required this.inicio,
    required this.fin,
    required this.color,
  });

  final int dias;
  final ComputoDias computo;
  final DateTime inicio;
  final DateTime fin;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          '$dias ${computo.etiquetaDias(dias)}',
          style: AppTextStyles.subtitle.copyWith(color: color, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 2),
        Text(TramiteItem.periodo(inicio, fin), style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurface)),
      ],
    );
  }
}

class _Saldo extends StatelessWidget {
  const _Saldo({required this.restante, required this.total, required this.color});

  final int restante;
  final int total;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: <Widget>[
        Text('Saldo tras solicitud', style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
        const SizedBox(height: 2),
        Text(
          '$restante de $total',
          style: AppTextStyles.subtitle.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
            fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
