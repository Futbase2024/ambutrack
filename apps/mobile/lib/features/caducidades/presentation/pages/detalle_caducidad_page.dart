import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../bloc/caducidades_bloc.dart';
import '../bloc/caducidades_event.dart';
import '../bloc/caducidades_state.dart';
import '../cubit/lotes_linea_cubit.dart';
import '../widgets/detalle/detalle_cabecera.dart';
import '../widgets/detalle/detalle_datos_card.dart';
import '../widgets/detalle/detalle_dock.dart';
import '../widgets/detalle/detalle_lotes_card.dart';
import '../widgets/detalle/detalle_producto_card.dart';

/// Detalle de un material con caducidad: cuenta atrás, datos del lote
/// y dock con "Marcar como repuesto" / "Avisar a almacén"
class DetalleCaducidadPage extends StatelessWidget {
  const DetalleCaducidadPage({super.key, required this.item, required this.vehiculoId});

  final StockVehiculoEntity item;
  final String vehiculoId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<LotesLineaCubit>(
      create: (_) => LotesLineaCubit(repository: getIt(), stockVehiculoId: item.id)..cargar(),
      child: _DetalleVista(item: item, vehiculoId: vehiculoId),
    );
  }
}

class _DetalleVista extends StatelessWidget {
  const _DetalleVista({required this.item, required this.vehiculoId});

  final StockVehiculoEntity item;
  final String vehiculoId;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CaducidadesBloc, CaducidadesState>(
      listener: (BuildContext context, CaducidadesState state) {
        state.maybeWhen(
          accionExitosa: (mensaje, vehiculoIdEstado) =>
              context.read<CaducidadesBloc>().add(CaducidadesEvent.cargarCaducidades(vehiculoId: vehiculoId)),
          orElse: () {},
        );
      },
      builder: (BuildContext context, CaducidadesState state) {
        // Item actualizado de la lista; mientras carga, el último conocido
        final StockVehiculoEntity actual = state.maybeWhen(
          loaded: (items, vehiculoIdEstado, filtro, total, ok, proximos, criticos, caducados, refresh) =>
              items.firstWhere((StockVehiculoEntity i) => i.id == item.id, orElse: () => item),
          orElse: () => item,
        );
        return Scaffold(
          backgroundColor: AppColors.surface,
          bottomNavigationBar: DetalleDock(item: actual, vehiculoId: vehiculoId),
          body: Column(
            children: <Widget>[
              DetalleCabecera(item: actual, vehiculoId: vehiculoId),
              Expanded(
                child: SafeArea(
                  top: false,
                  bottom: false,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    children: <Widget>[
                      DetalleProductoCard(item: actual),
                      const SizedBox(height: 16),
                      DetalleDatosCard(item: actual),
                      const SizedBox(height: 16),
                      DetalleLotesCard(
                        productoNombre: actual.productoNombre ?? 'Material',
                        onCambio: () => context
                            .read<CaducidadesBloc>()
                            .add(CaducidadesEvent.cargarCaducidades(vehiculoId: vehiculoId)),
                      ),
                    ],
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
