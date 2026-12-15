import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../../cubit/lotes_linea_cubit.dart';
import '../dialogs/editar_lote_dialog.dart';

final DateFormat _formato = DateFormat('dd/MM/yyyy');

/// Lotes de la línea (lote, caducidad y unidades), con edición por lote.
///
/// [onCambio] se llama tras guardar un lote para recargar la lista de caducidades.
class DetalleLotesCard extends StatelessWidget {
  const DetalleLotesCard({super.key, required this.productoNombre, required this.onCambio});

  final String productoNombre;
  final VoidCallback onCambio;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LotesLineaCubit, LotesLineaState>(
      builder: (BuildContext context, LotesLineaState state) {
        if (state.cargando) {
          return const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()));
        }
        final String? error = state.error;
        return AppTarjeta(
          radio: 16,
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                child: Text('Lotes (${state.lotes.length})', style: AppTextStyles.subtitle),
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(error, style: AppTextStyles.caption.copyWith(color: AppColors.error)),
                ),
              if (state.lotes.isEmpty && error == null)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    'Sin lotes registrados',
                    style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
                  ),
                ),
              for (final LoteVehiculoEntity l in state.lotes)
                _FilaLote(lote: l, onEditar: () => _editar(context, l)),
            ],
          ),
        );
      },
    );
  }

  Future<void> _editar(BuildContext context, LoteVehiculoEntity original) async {
    final LotesLineaCubit cubit = context.read<LotesLineaCubit>();
    final bool? guardado = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => EditarLoteDialog(
        lote: original,
        productoNombre: productoNombre,
        onGuardar: ({String? lote, DateTime? fechaCaducidad, required int cantidad}) =>
            cubit.editar(loteId: original.id, lote: lote, fechaCaducidad: fechaCaducidad, cantidad: cantidad),
      ),
    );
    if (guardado == true) {
      onCambio();
    }
  }
}

class _FilaLote extends StatelessWidget {
  const _FilaLote({required this.lote, required this.onEditar});

  final LoteVehiculoEntity lote;
  final VoidCallback onEditar;

  @override
  Widget build(BuildContext context) {
    final DateTime? f = lote.fechaCaducidad;
    return DecoratedBox(
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.outline))),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(lote.lote ?? 'Sin lote', style: AppTextStyles.body.copyWith(color: AppColors.onSurface)),
                  Text(
                    '${lote.cantidad} uds · ${f == null ? 'Sin caducidad' : 'Caduca ${_formato.format(f)}'}',
                    style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
                  ),
                ],
              ),
            ),
            if (f != null) IntrinsicWidth(child: AppBadgeEstado(estilo: _estilo(lote))),
            IconButton(
              onPressed: onEditar,
              tooltip: 'Editar lote',
              icon: const Icon(Icons.edit_outlined, color: AppColors.secondaryLight),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            ),
          ],
        ),
      ),
    );
  }

  static AppBadgeEstilo _estilo(LoteVehiculoEntity l) {
    final int dias = l.diasParaCaducar ?? 999;
    if (dias < 0) {
      return AppBadgeEstilo.error('Caducado');
    }
    if (dias <= 30) {
      return AppBadgeEstilo.aviso(dias == 0 ? 'Hoy' : '$dias días');
    }
    return AppBadgeEstilo.ok('Vigente');
  }
}
