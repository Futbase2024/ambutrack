import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../../../pedido_material/presentation/widgets/pedido_resultado.dart';
import '../cubit/consumo_material_cubit.dart';

/// Barra inferior: pedir reposición (sí/no) y "Registrar material"
class ConsumoBarraInferior extends StatelessWidget {
  const ConsumoBarraInferior({super.key});

  @override
  Widget build(BuildContext context) {
    final ConsumoMaterialState s = context.watch<ConsumoMaterialCubit>().state;
    if (s.totalLineas == 0) {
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
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: s.pedirReposicion,
                activeThumbColor: AppColors.primary,
                onChanged: s.guardando ? null : (_) => context.read<ConsumoMaterialCubit>().alternarReposicion(),
                title: const Text('Pedir reposición a farmacia', style: AppTextStyles.body),
              ),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: s.guardando ? null : () => _guardar(context),
                  icon: s.guardando
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.check),
                  label: Text(s.totalLineas == 1 ? 'Registrar 1 material' : 'Registrar ${s.totalLineas} materiales'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    minimumSize: const Size(0, 48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _guardar(BuildContext context) async {
    final GuardadoConsumo g = await context.read<ConsumoMaterialCubit>().guardar();
    if (!context.mounted) {
      return;
    }
    final ResultadoConsumoServicio? r = g.resultado;
    if (r == null) {
      await showProfessionalResultDialog(
        context,
        title: 'No se ha registrado',
        message: g.error ?? 'Error desconocido',
        icon: Icons.error_outline,
        iconColor: AppColors.error,
      );
      return;
    }
    await showProfessionalResultDialog(
      context,
      title: 'Material registrado',
      message: _mensaje(r),
      icon: Icons.check_circle_outline,
      iconColor: AppColors.success,
    );
  }

  static String _mensaje(ResultadoConsumoServicio r) {
    final StringBuffer b = StringBuffer('Descontado del vehículo:\n');
    for (final LineaConsumoResultado c in r.consumos) {
      b.writeln('• ${c.producto} ×${c.cantidad}${c.sinStock > 0 ? ' (${c.sinStock} no constaban)' : ''}');
    }
    final ResultadoPedidoReposicion? p = r.pedido;
    if (p != null) {
      b
        ..writeln()
        ..write(
          textoResultadoReposicion(
            creadas: p.creadas,
            omitidas: p.omitidas,
            intro: 'Pedido a farmacia:',
          ),
        );
    }
    return b.toString().trim();
  }
}
