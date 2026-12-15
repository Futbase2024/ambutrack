import 'package:material_ui/material_ui.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_sizes.dart';
import '../../../../core/theme/app_text_styles.dart';
import 'card/traslado_card_layouts.dart';
import 'estado_traslado_ui.dart';

/// Tarjeta responsive de un traslado en la lista
/// - Móvil (< 600 px): layout vertical compacto
/// - Tablet (≥ 600 px): layout horizontal en 2 columnas
class TrasladoCard extends StatelessWidget {
  const TrasladoCard({
    required this.traslado,
    required this.onTap,
    this.onCambiarEstado,
    super.key,
  });

  final TrasladoEntity traslado;
  final VoidCallback onTap;
  final void Function(EstadoTraslado)? onCambiarEstado;

  @override
  Widget build(BuildContext context) {
    final EstadoTraslado? estado = EstadoTraslado.fromValue(traslado.estado);
    final Color color = estado?.color ?? AppColors.gray500;
    final bool estrecho = MediaQuery.sizeOf(context).width < 600;
    final bool esIda = traslado.tipoTraslado?.toUpperCase() == 'IDA';
    final EstadoTraslado? siguiente = (estado?.estaEnCurso ?? false) ? estado!.siguiente : null;
    final BorderRadius radio = BorderRadius.circular(AppSizes.radiusLarge);

    return Container(
      margin: const EdgeInsets.only(bottom: AppSizes.spacingMedium),
      decoration: BoxDecoration(
        borderRadius: radio,
        boxShadow: <BoxShadow>[
          BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Material(
        color: Colors.white,
        borderRadius: radio,
        child: InkWell(
          onTap: onTap,
          borderRadius: radio,
          child: Container(
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: esIda ? AppColors.primary : AppColors.emergency, width: 4)),
              borderRadius: radio,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: estrecho
                      ? TrasladoCardNarrow(traslado: traslado, estado: estado, color: color)
                      : TrasladoCardWide(traslado: traslado, estado: estado, color: color),
                ),
                if (onCambiarEstado != null && siguiente != null)
                  _BotonSiguienteEstado(estado: siguiente, onTap: () => onCambiarEstado!(siguiente)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Acción rápida inferior: pasar al siguiente estado (zona táctil de 56 px)
class _BotonSiguienteEstado extends StatelessWidget {
  const _BotonSiguienteEstado({required this.estado, required this.onTap});

  final EstadoTraslado estado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color color = estado.color;
    return DecoratedBox(
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.gray200))),
      child: Material(
        color: color.withValues(alpha: 0.06),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(AppSizes.radiusLarge)),
        child: InkWell(
          onTap: onTap,
          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(AppSizes.radiusLarge)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(estado.icono, size: 20, color: color),
                const SizedBox(width: AppSizes.spacingSmall),
                Flexible(
                  child: Text(
                    estado.accion,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.button.copyWith(color: color, fontSize: 15),
                  ),
                ),
                const SizedBox(width: AppSizes.spacingSmall),
                Icon(Icons.arrow_forward, size: 18, color: color),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
