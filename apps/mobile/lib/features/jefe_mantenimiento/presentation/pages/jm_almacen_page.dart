import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../../../../core/widgets/modo/selector_modo.dart';
import '../../../../core/widgets/states/app_empty_state.dart';
import '../cubit/jm_almacen_cubit.dart';
import '../cubit/jm_solicitudes_cubit.dart';
import '../utils/jm_resumen_flota.dart';
import '../widgets/jm_comunes.dart';
import '../widgets/jm_movimientos_lista.dart';
import '../widgets/jm_solicitudes_seccion.dart';
import '../widgets/jm_tiles.dart';
import '../widgets/jm_transferir_sheet.dart';

/// Solicitudes de reposición y stock del almacén por producto y lote, con transferencia a vehículo
class JmAlmacenPage extends StatelessWidget {
  const JmAlmacenPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: <BlocProvider<dynamic>>[
        BlocProvider<JmAlmacenCubit>(create: (_) => getIt<JmAlmacenCubit>()..cargar()),
        BlocProvider<JmSolicitudesCubit>(create: (_) => getIt<JmSolicitudesCubit>()..cargar()),
      ],
      child: const _JmAlmacenView(),
    );
  }
}

class _JmAlmacenView extends StatelessWidget {
  const _JmAlmacenView();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<JmAlmacenCubit, JmAlmacenState>(
      builder: (BuildContext context, JmAlmacenState state) {
        final JmAlmacenCubit cubit = context.read<JmAlmacenCubit>();
        return ColoredBox(
          color: AppColors.surface,
          child: Column(
            children: <Widget>[
              AppCabecera(
                titulo: 'Almacén',
                mostrarAtras: false,
                acciones: const <Widget>[SelectorModoChip()],
                inferior: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: FilterChip(
                    label: const Text('Solo stock bajo o caducidad próxima'),
                    selected: state.soloAtencion,
                    selectedColor: AppColors.primarySoft,
                    onSelected: (_) => cubit.alternarFiltro(),
                  ),
                ),
              ),
              Expanded(
                child: JmCargaView(
                  carga: state.carga,
                  error: state.error,
                  onReintentar: cubit.cargar,
                  child: RefreshIndicator(
                    onRefresh: () => Future.wait<void>(<Future<void>>[
                      cubit.cargar(),
                      context.read<JmSolicitudesCubit>().cargar(),
                    ]),
                    color: AppColors.primary,
                    child: _Lista(lineas: state.visibles, movimientos: state.movimientos),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Lista extends StatelessWidget {
  const _Lista({required this.lineas, required this.movimientos});

  final List<JmLineaStock> lineas;
  final List<MovimientoAlmacenEntity> movimientos;

  @override
  Widget build(BuildContext context) {
    // Primer elemento: solicitudes de reposición; último: el registro de movimientos
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: lineas.length + 2,
      separatorBuilder: (_, int i) =>
          i > 0 && i < lineas.length ? const JmDivisor() : const SizedBox(height: 16),
      itemBuilder: (BuildContext context, int indice) {
        if (indice == 0) {
          return const JmSolicitudesSeccion();
        }
        final int i = indice - 1;
        if (i == lineas.length) {
          return Column(
            children: <Widget>[
              if (lineas.isEmpty)
                const AppEmptyState(icon: Icons.inventory_2_outlined, title: 'No hay material que mostrar'),
              JmMovimientosSeccion(movimientos: movimientos),
            ],
          );
        }
        final JmLineaStock l = lineas[i];
        return JmMaterialTile(
          linea: l,
          accion: l.stock.cantidadDisponible >= 1
              ? IconButton(
                  onPressed: () => mostrarTransferirSheet(context, l),
                  tooltip: 'Transferir a vehículo',
                  icon: const Icon(Icons.local_shipping_outlined, color: AppColors.primary),
                )
              : null,
        );
      },
    );
  }
}
