import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import 'jp_comunes.dart';
import 'jp_elementos.dart';
import 'jp_formato.dart';

const List<FontFeature> _tabulares = <FontFeature>[FontFeature.tabularFigures()];

/// Jornada ya corregida por jefatura, con la constancia de quién y por qué
class JpCorreccionCard extends StatelessWidget {
  const JpCorreccionCard({super.key, required this.correccion});

  final CorreccionFichajeEntity correccion;

  static String _rango(DateTime? a, DateTime? b) =>
      '${a == null ? '—' : JpFormato.hora(a)} – ${b == null ? '—' : JpFormato.hora(b)}';

  @override
  Widget build(BuildContext context) {
    final CorreccionFichajeEntity c = correccion;
    final bool hayAnterior = c.entradaAnterior != null || c.salidaAnterior != null;
    return AppTarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      JpFormato.mayus(c.personalNombre),
                      style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface),
                    ),
                    Text(
                      JpFormato.diaMes(c.entradaNueva),
                      style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const JpChip.ok('Corregido'),
            ],
          ),
          const SizedBox(height: 8),
          JpCajaDatos(
            fondo: AppColors.secondarySoft.withValues(alpha: 0.6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '${_rango(c.entradaNueva, c.salidaNueva)} (ajustado)',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.onSurface,
                    fontWeight: FontWeight.w600,
                    fontFeatures: _tabulares,
                  ),
                ),
                if (hayAnterior)
                  Text(
                    'Antes: ${_rango(c.entradaAnterior, c.salidaAnterior)}',
                    style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted, fontFeatures: _tabulares),
                  ),
                const SizedBox(height: 2),
                Text(
                  'Corregido por ${c.corregidoPorNombre ?? 'JEFATURA'} · "${c.motivo}"',
                  style: AppTextStyles.caption.copyWith(color: AppColors.onSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
