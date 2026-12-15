import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../domain/historial/evento_historial.dart';

/// Cabecera fija del historial: atrás, título, vehículo y chips por tipo
///
/// [filtro] null = "Todos".
class HistorialCabecera extends StatelessWidget {
  const HistorialCabecera({super.key, required this.subtitulo, required this.filtro, required this.onFiltro});

  final String? subtitulo;
  final TipoEventoHistorial? filtro;
  final ValueChanged<TipoEventoHistorial?> onFiltro;

  @override
  Widget build(BuildContext context) {
    final String? sub = subtitulo;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surfaceCard,
        border: Border(bottom: BorderSide(color: AppColors.outline)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.only(left: 8, right: 16),
                child: Row(
                  children: <Widget>[
                    IconButton(
                      onPressed: () => context.pop(),
                      icon: const Icon(Icons.arrow_back, color: AppColors.onSurface),
                      tooltip: 'Volver a Mi vehículo',
                      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Historial del vehículo',
                            style: AppTextStyles.title.copyWith(color: AppColors.onSurface, letterSpacing: -0.2),
                          ),
                          if (sub != null)
                            Text(
                              sub,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.onSurfaceMuted,
                                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _Chips(filtro: filtro, onFiltro: onFiltro),
            ],
          ),
        ),
      ),
    );
  }
}

class _Chips extends StatelessWidget {
  const _Chips({required this.filtro, required this.onFiltro});

  final TipoEventoHistorial? filtro;
  final ValueChanged<TipoEventoHistorial?> onFiltro;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: <Widget>[
          _Chip(label: 'Todos', activo: filtro == null, onTap: () => onFiltro(null)),
          for (final TipoEventoHistorial tipo in TipoEventoHistorial.values) ...<Widget>[
            const SizedBox(width: 8),
            _Chip(label: tipo.etiqueta, activo: filtro == tipo, onTap: () => onFiltro(tipo)),
          ],
        ],
      ),
    );
  }
}

/// Chip pill: activo relleno en azul, inactivo con borde
class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.activo, required this.onTap});

  final String label;
  final bool activo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: activo,
      child: Material(
        color: activo ? AppColors.primary : AppColors.surface,
        shape: StadiumBorder(side: BorderSide(color: activo ? AppColors.primary : AppColors.outline)),
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: Container(
            constraints: const BoxConstraints(minHeight: 40),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Text(
              label,
              style: AppTextStyles.caption.copyWith(
                fontSize: 13,
                color: activo ? Colors.white : AppColors.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
