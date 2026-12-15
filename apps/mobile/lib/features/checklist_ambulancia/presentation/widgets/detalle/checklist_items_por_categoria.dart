import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../../core/widgets/tarjetas/app_tarjeta.dart';

/// Sección de una categoría con sus elementos correctos (o no aplica)
class ChecklistCategoriaOkSection extends StatelessWidget {
  const ChecklistCategoriaOkSection({super.key, required this.categoria, required this.items});

  final CategoriaChecklist categoria;
  final List<ItemChecklistEntity> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ChecklistSeccionTitulo(texto: categoria.nombre),
        const SizedBox(height: 12),
        AppTarjeta(
          radio: 16,
          padding: EdgeInsets.zero,
          child: Column(
            children: <Widget>[
              for (int i = 0; i < items.length; i++) ...<Widget>[
                if (i > 0) const Divider(height: 1, thickness: 1, color: AppColors.outline),
                _FilaOk(item: items[i]),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Fila: nombre del elemento + badge OK / No aplica
class _FilaOk extends StatelessWidget {
  const _FilaOk({required this.item});

  final ItemChecklistEntity item;

  @override
  Widget build(BuildContext context) {
    final bool aplica = item.resultado == ResultadoItem.presente;
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              item.itemNombre,
              style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w400, color: AppColors.onSurface),
            ),
          ),
          const SizedBox(width: 8),
          AppBadgeEstado(estilo: aplica ? AppBadgeEstilo.ok('OK') : AppBadgeEstilo.neutro('No aplica')),
        ],
      ),
    );
  }
}

/// Observaciones generales del checklist
class ChecklistObservacionesCard extends StatelessWidget {
  const ChecklistObservacionesCard({super.key, required this.observaciones});

  final String observaciones;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const ChecklistSeccionTitulo(texto: 'Observaciones'),
        const SizedBox(height: 12),
        AppTarjeta(
          radio: 16,
          child: SizedBox(
            width: double.infinity,
            child: Text(
              observaciones,
              style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w400, color: AppColors.onSurface),
            ),
          ),
        ),
      ],
    );
  }
}

/// Título de sección del detalle (20 px, negrita)
class ChecklistSeccionTitulo extends StatelessWidget {
  const ChecklistSeccionTitulo({super.key, required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Text(texto, style: AppTextStyles.title.copyWith(color: AppColors.onSurface));
  }
}
