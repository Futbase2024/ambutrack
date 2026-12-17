import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/dialogs/confirmation_dialog.dart';
import 'package:ambutrack_web/features/taller/presentation/bloc/orden_reparacion_bloc.dart';
import 'package:ambutrack_web/features/taller/presentation/bloc/repuesto_orden_bloc.dart';
import 'package:ambutrack_web/features/taller/presentation/bloc/repuesto_orden_event.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/ordenes/orden_detail_dialog.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/ordenes/orden_form_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Abre el formulario de creación/edición de una orden
Future<void> showOrdenFormDialog(
  BuildContext context, {
  OrdenReparacionEntity? orden,
  OrdenReparacionEntity? plantilla,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext _) => BlocProvider<OrdenReparacionBloc>.value(
      value: context.read<OrdenReparacionBloc>(),
      child: OrdenFormDialog(orden: orden, plantilla: plantilla),
    ),
  );
}

/// Abre el detalle de una orden con su propio RepuestoOrdenBloc
Future<void> showOrdenDetailDialog(BuildContext context, OrdenReparacionEntity orden) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext _) => MultiBlocProvider(
      providers: <BlocProvider<dynamic>>[
        BlocProvider<OrdenReparacionBloc>.value(value: context.read<OrdenReparacionBloc>()),
        BlocProvider<RepuestoOrdenBloc>(
          create: (BuildContext _) => getIt<RepuestoOrdenBloc>()..add(RepuestoOrdenLoadRequested(ordenId: orden.id)),
        ),
      ],
      child: OrdenDetailDialog(orden: orden),
    ),
  );
}

/// Pide confirmación para los cambios de estado delicados (anular, cerrar, reabrir).
/// Devuelve true si se puede continuar.
Future<bool> confirmarCambioEstadoOrden(
  BuildContext context,
  EstadoOrdenReparacion actual,
  EstadoOrdenReparacion destino,
) async {
  final bool anular = destino == EstadoOrdenReparacion.anulada;
  final bool cerrar = destino == EstadoOrdenReparacion.cerrada;
  final bool reabrir = actual == EstadoOrdenReparacion.finalizada || actual == EstadoOrdenReparacion.anulada;
  if (!anular && !cerrar && !reabrir) {
    return true;
  }
  final Color color = anular ? AppColors.error : (cerrar ? AppColors.secondaryDark : AppColors.warning);
  final bool? ok = await showSimpleConfirmationDialog(
    context: context,
    title: anular ? 'Anular orden' : (cerrar ? 'Cerrar orden' : 'Reabrir orden'),
    message: anular
        ? '¿Seguro que deseas anular esta orden?\n\nNo podrá modificarse después.'
        : cerrar
        ? '¿Seguro que deseas cerrar esta orden?\n\nLos repuestos y datos quedarán bloqueados.'
        : '¿Seguro que deseas reabrir esta orden?\n\nPasará a "${destino.displayName}".',
    confirmText: anular ? 'Anular' : (cerrar ? 'Cerrar orden' : 'Reabrir'),
    icon: anular ? Icons.block : (cerrar ? Icons.lock_outline : Icons.lock_open_outlined),
    iconColor: color,
    confirmButtonColor: color,
  );
  return ok == true;
}
