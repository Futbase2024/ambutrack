import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/error_mapper.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../cubit/vehiculo_asignado_cubit.dart';
import 'seleccion_vehiculo_dialog.dart';

/// Flujo de selección manual de vehículo
///
/// 1. Comprueba que el usuario tenga empresa asignada
/// 2. Carga los vehículos de la empresa (con diálogo de carga)
/// 3. Muestra el diálogo de selección y notifica el vehículo elegido
Future<void> mostrarSeleccionVehiculoManual(
  BuildContext context, {
  required void Function(VehiculoEntity vehiculo) onSeleccionado,
}) async {
  final AuthState authState = context.read<AuthBloc>().state;
  final String? empresaId = authState is AuthAuthenticated ? authState.personal?.empresaId : null;

  if (empresaId == null || empresaId.isEmpty) {
    await showProfessionalResultDialog(
      context,
      title: 'Sin empresa asignada',
      message: 'Tu usuario no tiene empresa asignada. Contacta con el administrador.',
      icon: Icons.error_outline,
      iconColor: AppColors.error,
    );
    return;
  }

  final VehiculoAsignadoCubit cubit = context.read<VehiculoAsignadoCubit>();
  final VoidCallback cerrarCarga = showProfessionalLoadingDialog(context, title: 'Cargando vehículos...');

  final List<VehiculoEntity> vehiculos;
  try {
    vehiculos = await cubit.obtenerVehiculosEmpresa(empresaId);
  } catch (e) {
    cerrarCarga();
    debugPrint('❌ Error al cargar vehículos: $e');
    if (context.mounted) {
      await showProfessionalResultDialog(
        context,
        title: 'Error',
        message: ErrorMapper.mensaje(e, accion: 'cargar los vehículos'),
        icon: Icons.error_outline,
        iconColor: AppColors.error,
      );
    }
    return;
  }

  cerrarCarga();
  if (!context.mounted) return;

  if (vehiculos.isEmpty) {
    await showProfessionalResultDialog(
      context,
      title: 'Sin vehículos',
      message: 'No hay vehículos disponibles.',
      icon: Icons.warning_amber_rounded,
      iconColor: AppColors.warning,
    );
    return;
  }

  await showDialog<void>(
    context: context,
    builder: (_) => SeleccionVehiculoDialog(
      vehiculos: vehiculos,
      onVehiculoSeleccionado: onSeleccionado,
    ),
  );
}
