import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Chip de ubicación GPS bajo el botón de fichaje.
///
/// - Buscando: gris con indicador.
/// - Precisión ≤ 50 m: verde "Ubicación detectada · ±X m".
/// - Precisión > 50 m o sin ubicación: ámbar y tocable para reintentar.
class IndicadorPrecisionGps extends StatelessWidget {
  const IndicadorPrecisionGps({super.key, required this.ubicando, required this.onReintentar, this.precision});

  final bool ubicando;

  /// Metros; null si no se ha podido obtener la ubicación
  final double? precision;
  final VoidCallback onReintentar;

  /// Por encima de esta precisión se ofrece mejorarla
  static const double precisionBaja = 50;

  @override
  Widget build(BuildContext context) {
    final double? metros = precision;
    final _Config c = ubicando
        ? const _Config(AppColors.surfaceSubtle, AppColors.onSurfaceMuted, null, 'Obteniendo ubicación…')
        : metros == null
            ? const _Config(AppColors.surfaceSubtle, AppColors.warning, Icons.location_off_rounded,
                'Sin ubicación · Reintentar')
            : metros > precisionBaja
                ? _Config(AppColors.surfaceSubtle, AppColors.warning, Icons.location_searching_rounded,
                    'Precisión baja · ±${metros.round()} m · Mejorar')
                : _Config(AppColors.secondarySoft, AppColors.secondary, Icons.location_on,
                    'Ubicación detectada · ±${metros.round()} m');
    final bool tocable = !ubicando && (metros == null || metros > precisionBaja);
    final BorderRadius radio = BorderRadius.circular(999);

    return Material(
      color: c.fondo,
      borderRadius: radio,
      child: InkWell(
        onTap: tocable ? onReintentar : null,
        borderRadius: radio,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (c.icono == null)
                SizedBox.square(
                  dimension: 14,
                  child: CircularProgressIndicator(strokeWidth: 2, color: c.acento),
                )
              else
                Icon(c.icono, size: 16, color: c.acento),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  c.texto,
                  style: AppTextStyles.caption.copyWith(
                    color: metros != null && !tocable && !ubicando ? AppColors.onSecondary : c.acento,
                    height: 16 / 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Config {
  const _Config(this.fondo, this.acento, this.icono, this.texto);

  final Color fondo;
  final Color acento;
  final IconData? icono;
  final String texto;
}
