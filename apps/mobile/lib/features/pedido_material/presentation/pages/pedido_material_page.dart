import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../../../vehiculo/presentation/widgets/vehiculo_asignado_gate.dart';
import '../cubit/pedido_material_cubit.dart';
import '../widgets/pedido_barra_inferior.dart';
import '../widgets/pedido_cabecera.dart';
import '../widgets/pedido_listas.dart';

/// "Pedir material": varios productos de la ambulancia (dotación o catálogo) en un solo pedido a farmacia
class PedidoMaterialPage extends StatelessWidget {
  const PedidoMaterialPage({super.key});

  @override
  Widget build(BuildContext context) {
    return VehiculoAsignadoGate(
      envoltorio: (Widget cuerpo) => Scaffold(
        backgroundColor: AppColors.surface,
        body: Column(
          children: <Widget>[
            const PedidoCabecera(),
            Expanded(child: SafeArea(top: false, child: cuerpo)),
          ],
        ),
      ),
      builder: (BuildContext context, String vehiculoId) => BlocProvider<PedidoMaterialCubit>(
        create: (_) => PedidoMaterialCubit(getIt(), vehiculoId: vehiculoId)..cargar(),
        child: const _PedidoView(),
      ),
    );
  }
}

class _PedidoView extends StatelessWidget {
  const _PedidoView();

  @override
  Widget build(BuildContext context) {
    final String? matricula = context.select((PedidoMaterialCubit c) => c.state.matricula);
    return PopScope(
      canPop: context.select((PedidoMaterialCubit c) => c.state.totalLineas == 0),
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (!didPop) {
          _confirmarSalida(context);
        }
      },
      child: DefaultTabController(
        length: 2,
        child: Scaffold(
          backgroundColor: AppColors.surface,
          body: Column(
            children: <Widget>[
              PedidoCabecera(
                matricula: matricula,
                onBuscar: context.read<PedidoMaterialCubit>().buscar,
                onSolicitudes: () => context.push('/vehiculo/solicitudes'),
              ),
              const Expanded(
                child: SafeArea(
                  top: false,
                  bottom: false,
                  child: TabBarView(children: <Widget>[PedidoDotacionLista(), PedidoCatalogoLista()]),
                ),
              ),
            ],
          ),
          bottomNavigationBar: const PedidoBarraInferior(),
        ),
      ),
    );
  }

  /// Hay líneas sin enviar: confirmar antes de perderlas
  Future<void> _confirmarSalida(BuildContext context) async {
    final PedidoMaterialCubit cubit = context.read<PedidoMaterialCubit>();
    final bool? salir = await showProfessionalConfirmDialog(
      context,
      title: '¿Salir sin enviar?',
      message: 'El pedido tiene ${cubit.state.totalLineas} material(es) sin enviar. Si sales se perderán.',
      confirmLabel: 'Salir',
      cancelLabel: 'Seguir',
      icon: Icons.warning_amber_rounded,
      iconColor: AppColors.warning,
    );
    if (salir == true && context.mounted) {
      cubit.vaciar();
      Navigator.of(context).pop();
    }
  }
}
