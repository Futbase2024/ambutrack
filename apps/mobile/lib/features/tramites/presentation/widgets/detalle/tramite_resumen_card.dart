import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../lista/tramite_item.dart';

/// Tarjeta superior del detalle: tipo, periodo, estado y duración total
class TramiteResumenCard extends StatelessWidget {
  const TramiteResumenCard({super.key, required this.item, required this.duracion});

  final TramiteItem item;

  /// "5 días laborables" / "1 día completo" / "Horario parcial · 09:00–13:00"
  final String duracion;

  @override
  Widget build(BuildContext context) {
    return AppTarjeta(
      radio: 16,
      padding: EdgeInsets.zero,
      child: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _IconoTipo(icono: item.icono, color: item.color),
                const SizedBox(width: 12),
                Expanded(child: _TituloPeriodo(item: item)),
                const SizedBox(width: 8),
                AppBadgeEstado(estilo: item.badge),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.outline),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: <Widget>[
                Text('Duración total', style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    duracion,
                    textAlign: TextAlign.end,
                    style: AppTextStyles.subtitle.copyWith(color: AppColors.primary, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _IconoTipo extends StatelessWidget {
  const _IconoTipo({required this.icono, required this.color});

  final IconData icono;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
      child: Icon(icono, size: 24, color: color),
    );
  }
}

class _TituloPeriodo extends StatelessWidget {
  const _TituloPeriodo({required this.item});

  final TramiteItem item;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(item.titulo, style: AppTextStyles.title.copyWith(color: AppColors.onSurface)),
        const SizedBox(height: 2),
        Text(
          TramiteItem.periodo(item.inicio, item.fin),
          style: AppTextStyles.body.copyWith(color: AppColors.onSurfaceMuted, fontWeight: FontWeight.w400),
        ),
      ],
    );
  }
}
