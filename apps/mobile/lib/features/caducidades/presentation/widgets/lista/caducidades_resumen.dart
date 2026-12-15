import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../caducidad_vista.dart';

/// Tres tarjetas resumen (Caducado, En 30 días, OK) que funcionan como filtro
///
/// Tocar la activa quita el filtro ([onFiltro] recibe null).
class CaducidadesResumen extends StatelessWidget {
  const CaducidadesResumen({super.key, required this.conteos, required this.filtro, required this.onFiltro});

  final Map<GrupoCaducidad, int> conteos;
  final GrupoCaducidad? filtro;
  final ValueChanged<GrupoCaducidad?> onFiltro;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (final GrupoCaducidad grupo in GrupoCaducidad.values) ...<Widget>[
            if (grupo != GrupoCaducidad.values.first) const SizedBox(width: 8),
            Expanded(
              child: _TarjetaResumen(
                grupo: grupo,
                total: conteos[grupo] ?? 0,
                activa: filtro == grupo,
                onTap: () => onFiltro(filtro == grupo ? null : grupo),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TarjetaResumen extends StatelessWidget {
  const _TarjetaResumen({required this.grupo, required this.total, required this.activa, required this.onTap});

  final GrupoCaducidad grupo;
  final int total;
  final bool activa;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radio = BorderRadius.circular(16);
    return Semantics(
      button: true,
      selected: activa,
      label: '${grupo.etiqueta}: $total',
      child: Material(
        color: grupo.fondo,
        shape: RoundedRectangleBorder(
          borderRadius: radio,
          side: BorderSide(
            color: grupo.color.withValues(alpha: activa ? 0.6 : 0.3),
            width: activa ? 2 : 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radio,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  '$total',
                  style: AppTextStyles.title.copyWith(
                    color: grupo.color,
                    fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  grupo.etiqueta,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.caption.copyWith(color: AppColors.onSurface),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
