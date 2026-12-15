import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../cubit/pedido_material_cubit.dart';
import 'pedido_revision_sheet.dart';

/// Barra inferior fija con el número de materiales y el acceso a "Revisar pedido"
class PedidoBarraInferior extends StatelessWidget {
  const PedidoBarraInferior({super.key});

  @override
  Widget build(BuildContext context) {
    final int lineas = context.select((PedidoMaterialCubit c) => c.state.totalLineas);
    if (lineas == 0) {
      return const SizedBox.shrink();
    }
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surfaceCard,
        border: Border(top: BorderSide(color: AppColors.outline)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  lineas == 1 ? '1 material en el pedido' : '$lineas materiales en el pedido',
                  style: AppTextStyles.body.copyWith(color: AppColors.onSurface, fontWeight: FontWeight.w600),
                ),
              ),
              FilledButton.icon(
                onPressed: () => mostrarRevisionPedido(context),
                icon: const Icon(Icons.checklist_rtl),
                label: const Text('Revisar pedido'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  minimumSize: const Size(0, 48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
