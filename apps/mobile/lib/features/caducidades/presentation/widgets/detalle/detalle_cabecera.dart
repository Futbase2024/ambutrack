import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../caducidades_dialogos.dart';

enum _OpcionDetalle { editar, incidencia, eliminar }

/// Cabecera del detalle: atrás, título y menú con el resto de acciones
/// (editar, registrar incidencia y eliminar) que el diseño no muestra
class DetalleCabecera extends StatelessWidget {
  const DetalleCabecera({super.key, required this.item, required this.vehiculoId});

  final StockVehiculoEntity item;
  final String vehiculoId;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surfaceCard,
        border: Border(bottom: BorderSide(color: AppColors.outline)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 4, 8),
          child: Row(
            children: <Widget>[
              IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back, color: AppColors.onSurface),
                tooltip: 'Volver a Caducidades',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  'Detalle de producto',
                  style: AppTextStyles.title.copyWith(color: AppColors.onSurface, letterSpacing: -0.2),
                ),
              ),
              PopupMenuButton<_OpcionDetalle>(
                tooltip: 'Más acciones',
                icon: const Icon(Icons.more_vert, color: AppColors.onSurface),
                color: AppColors.surfaceCard,
                onSelected: (_OpcionDetalle opcion) => _ejecutar(context, opcion),
                itemBuilder: (_) => const <PopupMenuEntry<_OpcionDetalle>>[
                  PopupMenuItem<_OpcionDetalle>(
                    value: _OpcionDetalle.editar,
                    child: _ItemMenu(icono: Icons.edit_outlined, texto: 'Editar', color: AppColors.secondaryLight),
                  ),
                  PopupMenuItem<_OpcionDetalle>(
                    value: _OpcionDetalle.incidencia,
                    child: _ItemMenu(
                      icono: Icons.report_problem_outlined,
                      texto: 'Registrar incidencia',
                      color: AppColors.warning,
                    ),
                  ),
                  PopupMenuItem<_OpcionDetalle>(
                    value: _OpcionDetalle.eliminar,
                    child: _ItemMenu(icono: Icons.delete_outline, texto: 'Eliminar', color: AppColors.error),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _ejecutar(BuildContext context, _OpcionDetalle opcion) {
    switch (opcion) {
      case _OpcionDetalle.editar:
        mostrarDialogoEditarCaducidad(context, item: item);
      case _OpcionDetalle.incidencia:
        mostrarDialogoRegistrarIncidencia(context, item: item, vehiculoId: vehiculoId);
      case _OpcionDetalle.eliminar:
        confirmarEliminarCaducidad(context, item: item, vehiculoId: vehiculoId);
    }
  }
}

class _ItemMenu extends StatelessWidget {
  const _ItemMenu({required this.icono, required this.texto, required this.color});

  final IconData icono;
  final String texto;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Icon(icono, size: 20, color: color),
        const SizedBox(width: 12),
        Text(texto, style: AppTextStyles.body.copyWith(color: AppColors.onSurface)),
      ],
    );
  }
}
