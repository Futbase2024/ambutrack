import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../bloc/caducidades_bloc.dart';
import '../bloc/caducidades_event.dart';
import 'dialogs/editar_caducidad_dialog.dart';
import 'dialogs/registrar_incidencia_dialog.dart';
import 'dialogs/solicitud_reposicion_dialog.dart';

/// Acciones con diálogo sobre un item de caducidad
///
/// Compartidas por la lista de caducidades y la página de detalle.
/// Todas capturan el [CaducidadesBloc] antes de abrir el diálogo.

/// Muestra el diálogo para solicitar reposición de un item
Future<void> mostrarDialogoSolicitudReposicion(
  BuildContext context, {
  required StockVehiculoEntity item,
  required String vehiculoId,
}) async {
  final AuthState authState = context.read<AuthBloc>().state;
  if (authState is! AuthAuthenticated) return;

  final CaducidadesBloc bloc = context.read<CaducidadesBloc>();
  final String productoNombre = item.productoNombre ?? 'Sin nombre';

  final bool? result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => SolicitudReposicionDialog(
      productoNombre: productoNombre,
      cantidadActual: item.cantidadActual,
      onSolicitar: (int cantidad, String motivo) async {
        bloc.add(
          CaducidadesEvent.solicitarReposicion(
            vehiculoId: vehiculoId,
            productoId: item.productoId,
            productoNombre: productoNombre,
            cantidadSolicitada: cantidad,
            motivo: motivo,
            usuarioId: authState.user.id,
          ),
        );
      },
    ),
  );

  if (result == true) {
    debugPrint('✅ Solicitud de reposición enviada');
  }
}

/// Muestra el diálogo para registrar una incidencia de caducidad
Future<void> mostrarDialogoRegistrarIncidencia(
  BuildContext context, {
  required StockVehiculoEntity item,
  required String vehiculoId,
}) async {
  final AuthState authState = context.read<AuthBloc>().state;
  if (authState is! AuthAuthenticated || authState.personal == null) return;

  final CaducidadesBloc bloc = context.read<CaducidadesBloc>();
  final personal = authState.personal!;

  final bool? result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => RegistrarIncidenciaDialog(
      productoNombre: item.productoNombre ?? 'Sin nombre',
      onRegistrar: (String titulo, String descripcion) async {
        bloc.add(
          CaducidadesEvent.registrarIncidencia(
            vehiculoId: vehiculoId,
            titulo: titulo,
            descripcion: descripcion,
            reportadoPor: authState.user.id,
            reportadoPorNombre: personal.nombreCompleto,
            empresaId: personal.empresaId ?? '',
          ),
        );
      },
    ),
  );

  if (result == true) {
    debugPrint('✅ Incidencia registrada');
  }
}

/// Muestra el formulario de edición de un item
Future<void> mostrarDialogoEditarCaducidad(
  BuildContext context, {
  required StockVehiculoEntity item,
}) async {
  final AuthState authState = context.read<AuthBloc>().state;
  if (authState is! AuthAuthenticated) return;

  final CaducidadesBloc bloc = context.read<CaducidadesBloc>();

  await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => EditarCaducidadDialog(
      item: item,
      onGuardar: ({
        required cantidadActual,
        fechaCaducidad,
        lote,
        ubicacion,
        observaciones,
      }) async {
        bloc.add(
          CaducidadesEvent.actualizarItem(
            itemId: item.id,
            cantidadActual: cantidadActual,
            fechaCaducidad: fechaCaducidad,
            lote: lote,
            ubicacion: ubicacion,
            observaciones: observaciones,
          ),
        );
      },
    ),
  );
}

/// Pide confirmación y elimina el item; si se confirma, vuelve atrás
Future<void> confirmarEliminarCaducidad(
  BuildContext context, {
  required StockVehiculoEntity item,
  required String vehiculoId,
}) async {
  final AuthState authState = context.read<AuthBloc>().state;
  if (authState is! AuthAuthenticated) return;

  final CaducidadesBloc bloc = context.read<CaducidadesBloc>();

  final bool? confirmar = await showProfessionalConfirmDialog(
    context,
    title: '¿Eliminar item?',
    message: '¿Estás seguro de que deseas eliminar "${item.productoNombre ?? 'este item'}"?'
        '\n\nEsta acción no se puede deshacer.',
    confirmLabel: 'Eliminar',
    cancelLabel: 'Cancelar',
    icon: Icons.delete_forever,
    iconColor: AppColors.error,
  );

  if (confirmar == true && context.mounted) {
    bloc.add(
      CaducidadesEvent.eliminarItem(
        itemId: item.id,
        vehiculoId: vehiculoId,
        productoNombre: item.productoNombre ?? 'Sin nombre',
        usuarioId: authState.user.id,
      ),
    );

    // Volver a la página anterior
    Navigator.of(context).pop();
  }
}
