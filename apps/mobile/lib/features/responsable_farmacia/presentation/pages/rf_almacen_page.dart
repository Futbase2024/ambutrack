import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../../../../core/widgets/modo/selector_modo.dart';
import '../../../../core/widgets/states/app_empty_state.dart';
import '../cubit/rf_almacen_cubit.dart';
import '../utils/rf_linea_stock.dart';
import '../widgets/rf_material_tile.dart';
import '../widgets/rf_movimientos_lista.dart';
import '../widgets/rf_transferir_sheet.dart';

/// Stock del almacén por producto y lote, con transferencia a vehículo
class RfAlmacenPage extends StatelessWidget {
  const RfAlmacenPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<RfAlmacenCubit>(
      create: (_) => getIt<RfAlmacenCubit>()..cargar(),
      child: const _RfAlmacenView(),
    );
  }
}

class _RfAlmacenView extends StatelessWidget {
  const _RfAlmacenView();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RfAlmacenCubit, RfAlmacenState>(
      builder: (BuildContext context, RfAlmacenState state) {
        final RfAlmacenCubit cubit = context.read<RfAlmacenCubit>();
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
                child: JefaturaCargaView(
                  carga: state.carga,
                  error: state.error,
                  onReintentar: cubit.cargar,
                  child: RefreshIndicator(
                    onRefresh: cubit.cargar,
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

  final List<RfLineaStock> lineas;
  final List<MovimientoAlmacenEntity> movimientos;

  @override
  Widget build(BuildContext context) {
    // Último elemento: el registro de movimientos
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: lineas.length + 1,
      separatorBuilder: (_, int i) => i < lineas.length - 1 ? const JefaturaDivisor() : const SizedBox(height: 16),
      itemBuilder: (BuildContext context, int i) {
        if (i == lineas.length) {
          return Column(
            children: <Widget>[
              if (lineas.isEmpty)
                const AppEmptyState(icon: Icons.inventory_2_outlined, title: 'No hay material que mostrar'),
              RfMovimientosSeccion(movimientos: movimientos),
            ],
          );
        }
        final RfLineaStock l = lineas[i];
        return RfMaterialTile(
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
