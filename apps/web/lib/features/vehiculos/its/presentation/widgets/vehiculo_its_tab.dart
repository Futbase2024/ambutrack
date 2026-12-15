import 'dart:async';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/cubit/its_historial_cubit.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/cubit/its_historial_state.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/widgets/its_acciones.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/widgets/its_detail_panel.dart';
import 'package:ambutrack_web/features/vehiculos/widgets/gestion/flota_gestion_common.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Pestaña "ITS" de la ficha lateral del vehículo: estado, vencimiento y acceso al historial
class VehiculoItsTab extends StatelessWidget {
  const VehiculoItsTab({required this.vehiculoId, super.key});

  final String vehiculoId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ItsHistorialCubit>(
      create: (BuildContext _) => getIt<ItsHistorialCubit>(param1: vehiculoId)..cargar(),
      child: const _VehiculoItsCuerpo(),
    );
  }
}

class _VehiculoItsCuerpo extends StatelessWidget {
  const _VehiculoItsCuerpo();

  Future<void> _historial(BuildContext context, ItsEstadoVehiculoEntity e) async {
    final ItsHistorialCubit cubit = context.read<ItsHistorialCubit>();
    if (await ItsAcciones.historial(context, ItsVehiculoRef.desde(e))) {
      unawaited(cubit.cargar());
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ItsHistorialCubit, ItsHistorialState>(
      builder: (BuildContext context, ItsHistorialState state) {
        final ItsEstadoVehiculoEntity? e = state.estado;
        if (state.error != null) {
          return FlotaEmptyNote(state.error!);
        }
        if (e == null) {
          return state.cargando
              ? const FlotaTabLoading()
              : const FlotaEmptyNote('No hay datos de ITS de este vehículo');
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Expanded(child: ItsEstadoDetalle(estado: e)),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
              child: FlotaPanelButton(
                icon: Icons.history,
                label: 'Historial ITS (${state.items.length})',
                onPressed: () => _historial(context, e),
              ),
            ),
          ],
        );
      },
    );
  }
}
