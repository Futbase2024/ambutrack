import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../../../../core/widgets/jefatura/jefatura_motivo_dialog.dart';
import '../cubit/rf_lotes_vehiculo_cubit.dart';
import 'rf_mover_lote_sheet.dart';

final DateFormat _fecha = DateFormat('dd/MM/yyyy');

String _caducidad(DateTime? f) => f == null ? 'Sin caducidad' : 'Caduca ${_fecha.format(f)}';

enum _AccionLote { reponer, traspasar, devolver, baja }

/// Lotes de una línea de la dotación con Reponer (caducado, FEFO), Pasar a otro vehículo, Devolver al almacén
/// y Dar de baja.
/// [onCambio] recarga la ficha tras cualquier operación.
Future<void> mostrarLotesVehiculoSheet(
  BuildContext context,
  StockVehiculoEntity linea, {
  required VoidCallback onCambio,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: AppColors.surfaceCard,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => BlocProvider<RfLotesVehiculoCubit>(
      create: (_) => RfLotesVehiculoCubit(getIt(), getIt(), linea: linea)..cargar(),
      child: _LotesSheet(linea: linea, onCambio: onCambio),
    ),
  );
}

class _LotesSheet extends StatelessWidget {
  const _LotesSheet({required this.linea, required this.onCambio});

  final StockVehiculoEntity linea;
  final VoidCallback onCambio;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: BlocBuilder<RfLotesVehiculoCubit, RfLotesVehiculoState>(
        builder: (BuildContext context, RfLotesVehiculoState state) {
          final LoteAlmacenEntity? fefo = state.almacen.where((LoteAlmacenEntity l) => l.esFefo).firstOrNull;
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _CabeceraLotes(linea: linea, fefo: fefo),
                const SizedBox(height: 12),
                if (state.cargando || state.procesando)
                  const Center(
                    child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()),
                  )
                else if (state.error != null)
                  Text(state.error!, style: AppTextStyles.body.copyWith(color: AppColors.error))
                else if (state.lotes.isEmpty)
                  Text('La línea no tiene lotes.', style: AppTextStyles.body.copyWith(color: AppColors.onSurfaceMuted))
                else
                  for (final LoteVehiculoEntity l in state.lotes)
                    _FilaLote(lote: l, fefo: fefo, onAccion: (_AccionLote a) => _ejecutar(context, a, l, fefo)),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _ejecutar(
    BuildContext context,
    _AccionLote accion,
    LoteVehiculoEntity lote,
    LoteAlmacenEntity? fefo,
  ) async {
    final RfLotesVehiculoCubit cubit = context.read<RfLotesVehiculoCubit>();
    final Future<String?> operacion = switch (accion) {
      _AccionLote.reponer => _reponer(context, cubit, lote, fefo!),
      _AccionLote.traspasar => _mover(context, cubit, lote, DestinoMovimientoLote.vehiculo),
      _AccionLote.devolver => _mover(context, cubit, lote, DestinoMovimientoLote.almacen),
      _AccionLote.baja => _baja(context, cubit, lote),
    };
    final String? error = await operacion;
    if (error == 'cancelado' || !context.mounted) {
      return;
    }
    if (error == null) {
      onCambio();
    }
    await showProfessionalResultDialog(
      context,
      title: error == null ? 'Hecho' : 'Error',
      message: error ?? 'La dotación del vehículo se ha actualizado.',
      icon: error == null ? Icons.check_circle_outline : Icons.error_outline,
      iconColor: error == null ? AppColors.success : AppColors.error,
    );
  }

  Future<String?> _reponer(
    BuildContext context,
    RfLotesVehiculoCubit cubit,
    LoteVehiculoEntity lote,
    LoteAlmacenEntity fefo,
  ) async {
    final bool? ok = await showProfessionalConfirmDialog(
      context,
      title: 'Reponer lote',
      message:
          'Se dan de baja ${lote.cantidad} uds del lote ${lote.lote ?? 'sin lote'} y se envían '
          '${lote.cantidad} uds del lote ${fefo.lote ?? 'sin lote'} (${_caducidad(fefo.fechaCaducidad)}).',
      icon: Icons.autorenew,
      iconColor: AppColors.primary,
      confirmLabel: 'Reponer',
      cancelLabel: 'Cancelar',
    );
    return ok == true ? cubit.reponer(lote: lote, origen: fefo) : 'cancelado';
  }

  Future<String?> _mover(
    BuildContext context,
    RfLotesVehiculoCubit cubit,
    LoteVehiculoEntity lote,
    DestinoMovimientoLote inicial,
  ) async {
    final MovimientoLote? m = await mostrarMoverLoteSheet(
      context,
      lote: lote,
      producto: linea.productoNombre ?? 'Material',
      destinos: cubit.state.destinos,
      inicial: inicial,
    );
    if (m == null) {
      return 'cancelado';
    }
    final VehiculoEntity? destino = m.vehiculo;
    return destino != null
        ? cubit.traspasar(lote: lote, destino: destino, cantidad: m.cantidad, motivo: m.motivo)
        : cubit.devolver(lote: lote, cantidad: m.cantidad, motivo: m.motivo);
  }

  Future<String?> _baja(BuildContext context, RfLotesVehiculoCubit cubit, LoteVehiculoEntity lote) async {
    final String? motivo = await pedirMotivoJefatura(
      context,
      titulo: 'Dar de baja el lote',
      mensaje:
          'Las ${lote.cantidad} uds del lote ${lote.lote ?? 'sin lote'} salen del vehículo y no vuelven al almacén.',
      confirmar: 'Dar de baja',
      icono: Icons.delete_outline,
    );
    return motivo == null ? 'cancelado' : cubit.baja(lote: lote, motivo: motivo);
  }
}

/// Material de la línea y lote del almacén que antes caduca
class _CabeceraLotes extends StatelessWidget {
  const _CabeceraLotes({required this.linea, required this.fefo});

  final StockVehiculoEntity linea;
  final LoteAlmacenEntity? fefo;

  @override
  Widget build(BuildContext context) {
    final LoteAlmacenEntity? f = fefo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          (linea.productoNombre ?? 'Material').toUpperCase(),
          style: AppTextStyles.title.copyWith(color: AppColors.onSurface),
        ),
        Text(
          f == null
              ? 'Sin stock vigente en el almacén'
              : 'Almacén: ${f.disponible} uds del lote ${f.lote ?? 'sin lote'} '
                    '(${_caducidad(f.fechaCaducidad)})',
          style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
        ),
      ],
    );
  }
}

class _FilaLote extends StatelessWidget {
  const _FilaLote({required this.lote, required this.fefo, required this.onAccion});

  final LoteVehiculoEntity lote;
  final LoteAlmacenEntity? fefo;
  final ValueChanged<_AccionLote> onAccion;

  @override
  Widget build(BuildContext context) {
    final bool caducado = lote.caducado;
    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.outline)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(lote.lote ?? 'Sin lote', style: AppTextStyles.body.copyWith(color: AppColors.onSurface)),
                Text(
                  '${lote.cantidad} uds · ${_caducidad(lote.fechaCaducidad)}',
                  style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
                ),
              ],
            ),
          ),
          if (caducado) IntrinsicWidth(child: AppBadgeEstado(estilo: AppBadgeEstilo.error('Caducado'))),
          PopupMenuButton<_AccionLote>(
            tooltip: 'Acciones del lote',
            onSelected: onAccion,
            itemBuilder: (_) => <PopupMenuEntry<_AccionLote>>[
              if (caducado && fefo != null && lote.cantidad > 0)
                const PopupMenuItem<_AccionLote>(value: _AccionLote.reponer, child: Text('Reponer desde almacén')),
              if (!caducado && lote.cantidad > 0) ...<PopupMenuEntry<_AccionLote>>[
                const PopupMenuItem<_AccionLote>(value: _AccionLote.traspasar, child: Text('Pasar a otro vehículo')),
                const PopupMenuItem<_AccionLote>(value: _AccionLote.devolver, child: Text('Devolver al almacén')),
              ],
              if (lote.cantidad > 0)
                const PopupMenuItem<_AccionLote>(value: _AccionLote.baja, child: Text('Dar de baja')),
            ],
          ),
        ],
      ),
    );
  }
}
