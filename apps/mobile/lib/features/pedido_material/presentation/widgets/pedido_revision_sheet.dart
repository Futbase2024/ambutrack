import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../cubit/pedido_material_cubit.dart';
import 'pedido_resultado.dart';

/// Causas que puede elegir el técnico (oxígeno bajo la pone sola la lectura de botellas)
const List<CausaReposicion> causasPedido = <CausaReposicion>[
  CausaReposicion.falta,
  CausaReposicion.caducidad,
  CausaReposicion.deterioro,
  CausaReposicion.otro,
];

/// Hoja de revisión: líneas con su causa, observaciones y envío
Future<void> mostrarRevisionPedido(BuildContext context) {
  final PedidoMaterialCubit cubit = context.read<PedidoMaterialCubit>();
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    isDismissible: false,
    backgroundColor: AppColors.surfaceCard,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => BlocProvider<PedidoMaterialCubit>.value(value: cubit, child: const _RevisionSheet()),
  );
}

class _RevisionSheet extends StatefulWidget {
  const _RevisionSheet();

  @override
  State<_RevisionSheet> createState() => _RevisionSheetState();
}

class _RevisionSheetState extends State<_RevisionSheet> {
  final TextEditingController _observaciones = TextEditingController();

  @override
  void dispose() {
    _observaciones.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    final NavigatorState navigator = Navigator.of(context);
    final EnvioPedido envio = await context.read<PedidoMaterialCubit>().enviar(observaciones: _observaciones.text);
    if (!mounted) {
      return;
    }
    final ResultadoPedidoReposicion? r = envio.resultado;
    if (r == null) {
      await showProfessionalResultDialog(
        context,
        title: 'No se ha enviado el pedido',
        message: envio.error ?? 'Inténtalo de nuevo.',
        icon: Icons.error_outline,
        iconColor: AppColors.error,
      );
      return;
    }
    navigator.pop();
    await mostrarResultadoPedido(navigator.context, r);
  }

  @override
  Widget build(BuildContext context) {
    final PedidoMaterialState state = context.watch<PedidoMaterialCubit>().state;
    final List<LineaPedidoReposicion> lineas = state.lineas.values.toList();
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: Text(
                  'Revisar pedido${state.matricula == null ? '' : ' · ${state.matricula}'}',
                  style: AppTextStyles.title.copyWith(color: AppColors.onSurface),
                ),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: <Widget>[
                    for (final LineaPedidoReposicion l in lineas) _LineaRevision(linea: l, bloqueada: state.enviando),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _observaciones,
                      enabled: !state.enviando,
                      maxLines: 3,
                      maxLength: 300,
                      textInputAction: TextInputAction.newline,
                      decoration: const InputDecoration(
                        labelText: 'Observaciones (opcional)',
                        hintText: 'Ej.: gastado en el servicio de la mañana',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
              _BotonesRevision(enviando: state.enviando, onEnviar: lineas.isEmpty ? null : _enviar),
            ],
          ),
        ),
      ),
    );
  }
}

/// Material, unidades y causa (menú) de una línea
class _LineaRevision extends StatelessWidget {
  const _LineaRevision({required this.linea, required this.bloqueada});

  final LineaPedidoReposicion linea;
  final bool bloqueada;

  @override
  Widget build(BuildContext context) {
    final PedidoMaterialCubit cubit = context.read<PedidoMaterialCubit>();
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.outline))),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  linea.productoNombre,
                  style: AppTextStyles.body.copyWith(color: AppColors.onSurface, fontWeight: FontWeight.w600),
                ),
                Text('${linea.cantidad} uds', style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
              ],
            ),
          ),
          PopupMenuButton<CausaReposicion>(
            enabled: !bloqueada,
            initialValue: linea.causa,
            tooltip: 'Causa',
            onSelected: (CausaReposicion c) => cubit.cambiarCausa(linea.productoId, c),
            itemBuilder: (_) => <PopupMenuEntry<CausaReposicion>>[
              for (final CausaReposicion c in causasPedido) PopupMenuItem<CausaReposicion>(value: c, child: Text(c.nombre)),
            ],
            child: Chip(
              label: Text(linea.causa.nombre),
              avatar: const Icon(Icons.arrow_drop_down, size: 18),
              backgroundColor: AppColors.primarySoft,
              side: BorderSide.none,
            ),
          ),
          IconButton(
            onPressed: bloqueada
                ? null
                : () => cubit.fijarCantidad(productoId: linea.productoId, nombre: linea.productoNombre, cantidad: 0),
            icon: const Icon(Icons.delete_outline, color: AppColors.error),
            tooltip: 'Quitar del pedido',
          ),
        ],
      ),
    );
  }
}

class _BotonesRevision extends StatelessWidget {
  const _BotonesRevision({required this.enviando, required this.onEnviar});

  final bool enviando;
  final VoidCallback? onEnviar;

  @override
  Widget build(BuildContext context) {
    final RoundedRectangleBorder forma = RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Row(
        children: <Widget>[
          Expanded(
            child: OutlinedButton(
              onPressed: enviando ? null : () => Navigator.of(context).pop(),
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48), shape: forma),
              child: const Text('Seguir añadiendo'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton.icon(
              onPressed: enviando ? null : onEnviar,
              icon: enviando
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.send),
              label: const Text('Enviar'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                minimumSize: const Size(0, 48),
                shape: forma,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
