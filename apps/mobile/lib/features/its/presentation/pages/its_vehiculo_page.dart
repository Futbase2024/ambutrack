import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../cubit/its_vehiculo_cubit.dart';
import '../widgets/its_estado_actual_seccion.dart';
import '../widgets/its_form_sheet.dart';
import '../widgets/its_historial_tile.dart';

/// ITS de un vehículo: situación actual, intervalo de renovación e historial de inspecciones
class ItsVehiculoPage extends StatelessWidget {
  const ItsVehiculoPage({super.key, required this.vehiculoId});

  final String vehiculoId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ItsVehiculoCubit>(
      create: (_) => getIt<ItsVehiculoCubit>()..cargar(vehiculoId),
      child: BlocBuilder<ItsVehiculoCubit, ItsVehiculoState>(
        builder: (BuildContext context, ItsVehiculoState state) {
          final ItsEstadoVehiculoEntity? e = state.estado;
          return Scaffold(
            backgroundColor: AppColors.surface,
            body: Column(
              children: <Widget>[
                AppCabecera(titulo: e == null ? 'ITS del vehículo' : 'ITS · ${e.matricula.toUpperCase()}'),
                Expanded(
                  child: SafeArea(
                    top: false,
                    child: JefaturaCargaView(
                      carga: state.carga,
                      error: state.error,
                      onReintentar: () => context.read<ItsVehiculoCubit>().cargar(vehiculoId),
                      child: _Contenido(vehiculoId: vehiculoId, state: state),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido({required this.vehiculoId, required this.state});

  final String vehiculoId;
  final ItsVehiculoState state;

  @override
  @override
  Widget build(BuildContext context) {
    final ItsVehiculoCubit cubit = context.read<ItsVehiculoCubit>();
    return RefreshIndicator(
      onRefresh: () => cubit.cargar(vehiculoId),
      color: AppColors.primary,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          ItsEstadoActualSeccion(estado: state.estado, intervaloMeses: state.intervaloMeses),
          const SizedBox(height: 16),
          _BotonRegistrar(
            onPressed: state.guardando ? null : () => mostrarItsFormSheet(context, vehiculoId: vehiculoId),
          ),
          const SizedBox(height: 16),
          _HistorialSeccion(vehiculoId: vehiculoId, historial: state.historial),
        ],
      ),
    );
  }
}

/// Botón principal para dar de alta una nueva ITS
class _BotonRegistrar extends StatelessWidget {
  const _BotonRegistrar({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.add),
      label: const Text('Registrar ITS'),
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}

/// Historial de inspecciones del vehículo (editable desde cada fila)
class _HistorialSeccion extends StatelessWidget {
  const _HistorialSeccion({required this.vehiculoId, required this.historial});

  final String vehiculoId;
  final List<VehiculoItsEntity> historial;

  @override
  Widget build(BuildContext context) {
    return JefaturaSeccion(
      titulo: 'Historial de inspecciones',
      icono: Icons.history_rounded,
      child: historial.isEmpty
          ? const JefaturaVacio('Este vehículo no tiene inspecciones registradas.')
          : Column(
              children: <Widget>[
                for (final VehiculoItsEntity its in historial)
                  ItsHistorialTile(
                    its: its,
                    onEditar: () => mostrarItsFormSheet(context, vehiculoId: vehiculoId, its: its),
                  ),
              ],
            ),
    );
  }
}
