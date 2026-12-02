import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../bloc/checklist/checklist_bloc.dart';
import '../../bloc/checklist/checklist_event.dart';
import '../common/vehiculo_card_styles.dart';
import 'verificar_item_dialog.dart';

/// Sección de una categoría del checklist con sus items.
class ChecklistCategoriaSection extends StatelessWidget {
  const ChecklistCategoriaSection({super.key, required this.categoria, required this.items});

  final CategoriaChecklist categoria;
  final List<ItemChecklistEntity> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSizes.spacingMedium),
      decoration: VehiculoCardStyles.tarjeta(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(AppSizes.paddingMedium),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(AppSizes.radiusMedium)),
            ),
            child: Row(
              children: [
                Icon(_iconoCategoria(categoria), color: AppColors.primary, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    categoria.nombre,
                    style: AppTextStyles.subtitle.copyWith(color: AppColors.primary, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.all(12),
            itemCount: items.length,
            separatorBuilder: (context, index) => const Divider(height: 1),
            itemBuilder: (context, index) => _ItemChecklistTile(item: items[index]),
          ),
        ],
      ),
    );
  }

  IconData _iconoCategoria(CategoriaChecklist categoria) {
    switch (categoria) {
      case CategoriaChecklist.equiposTraslado:
        return Icons.airline_seat_flat;
      case CategoriaChecklist.equipoVentilacion:
        return Icons.air;
      case CategoriaChecklist.equipoDiagnostico:
        return Icons.monitor_heart;
      case CategoriaChecklist.equipoInfusion:
        return Icons.water_drop;
      case CategoriaChecklist.equipoEmergencia:
        return Icons.emergency;
      case CategoriaChecklist.vendajesAsistencia:
        return Icons.healing;
      case CategoriaChecklist.documentacion:
        return Icons.description;
    }
  }
}

/// Tile de un item individual del checklist (abre el diálogo de verificación).
class _ItemChecklistTile extends StatelessWidget {
  const _ItemChecklistTile({required this.item});

  final ItemChecklistEntity item;

  @override
  Widget build(BuildContext context) {
    final bool tieneObservaciones = item.observaciones != null && item.observaciones!.isNotEmpty;
    return InkWell(
      onTap: () => _verificar(context),
      borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: AppSizes.paddingSmall),
          child: Row(
            children: [
              _ResultadoIndicador(resultado: item.resultado),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.itemNombre, style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.gray900,
                      fontWeight: FontWeight.w600,
                    )),
                    if (item.cantidadRequerida != null) ...[
                      const SizedBox(height: 4),
                      Text('Cantidad: ${item.cantidadRequerida}', style: AppTextStyles.caption.copyWith(
                        fontWeight: FontWeight.w400,
                      )),
                    ],
                    if (tieneObservaciones) ...[
                      const SizedBox(height: 4),
                      Text(item.observaciones!, style: AppTextStyles.caption.copyWith(
                        color: AppColors.error,
                        fontWeight: FontWeight.w400,
                        fontStyle: FontStyle.italic,
                      )),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSizes.spacingSmall),
              const Icon(Icons.chevron_right, color: AppColors.gray400),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _verificar(BuildContext context) async {
    // El diálogo vive en otra ruta: se captura el BLoC antes de abrirlo
    final ChecklistBloc bloc = context.read<ChecklistBloc>();
    final VerificacionItemResultado? resultado = await showVerificarItemDialog(context, item: item);
    if (resultado == null) return;
    bloc.add(
      UpdateItemResultado(
        itemId: item.id,
        resultado: resultado.resultado,
        observaciones: resultado.observaciones,
      ),
    );
  }
}

/// Indicador circular del resultado actual del item.
class _ResultadoIndicador extends StatelessWidget {
  const _ResultadoIndicador({required this.resultado});

  final ResultadoItem resultado;

  @override
  Widget build(BuildContext context) {
    final Color color = colorResultado(resultado);
    final IconData? icono = switch (resultado) {
      ResultadoItem.presente => Icons.check,
      ResultadoItem.ausente => Icons.close,
      ResultadoItem.noAplica => null,
    };
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 2),
        color: resultado != ResultadoItem.presente ? color.withValues(alpha: 0.1) : null,
      ),
      child: icono == null ? null : Icon(icono, size: 16, color: color),
    );
  }
}
