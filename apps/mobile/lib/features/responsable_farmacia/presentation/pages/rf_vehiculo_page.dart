import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../../../its/presentation/widgets/its_ficha_seccion.dart';
import '../../../its/routes/its_routes.dart';
import '../../../oxigeno/presentation/widgets/oxigeno_vehiculo_seccion.dart';
import '../cubit/rf_vehiculo_cubit.dart';
import '../widgets/rf_equipamiento_seccion.dart';
import '../widgets/rf_lotes_vehiculo_sheet.dart';

/// Ficha sanitaria de un vehículo: ITS, dotación y lotes (reponer, devolver, baja)
class RfVehiculoPage extends StatelessWidget {
  const RfVehiculoPage({super.key, required this.vehiculoId});

  final String vehiculoId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<RfVehiculoCubit>(
      create: (_) => getIt<RfVehiculoCubit>()..cargar(vehiculoId),
      child: BlocBuilder<RfVehiculoCubit, RfVehiculoState>(
        builder: (BuildContext context, RfVehiculoState state) {
          final VehiculoEntity? v = state.vehiculo;
          return Scaffold(
            backgroundColor: AppColors.surface,
            body: Column(
              children: <Widget>[
                AppCabecera(
                  titulo: v == null ? 'Vehículo' : etiquetaVehiculo(v),
                  acciones: <Widget>[
                    if (v != null)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: AppBadgeEstado(estilo: estiloEstadoVehiculo(v.estado)),
                      ),
                  ],
                ),
                Expanded(
                  child: SafeArea(
                    top: false,
                    child: JefaturaCargaView(
                      carga: state.carga,
                      error: state.error,
                      onReintentar: () => context.read<RfVehiculoCubit>().cargar(vehiculoId),
                      child: v == null ? const SizedBox.shrink() : _Contenido(vehiculo: v, dotacion: state.dotacion),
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
  const _Contenido({required this.vehiculo, required this.dotacion});

  final VehiculoEntity vehiculo;
  final List<StockVehiculoEntity> dotacion;

  @override
  Widget build(BuildContext context) {
    final RfVehiculoCubit cubit = context.read<RfVehiculoCubit>();
    return RefreshIndicator(
      onRefresh: () => cubit.cargar(vehiculo.id),
      color: AppColors.primary,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          JefaturaSeccion(
            titulo: 'Datos',
            icono: Icons.airport_shuttle_rounded,
            child: Column(
              children: <Widget>[
                JefaturaDato(etiqueta: 'Tipo', valor: vehiculo.tipoVehiculo),
                JefaturaDato(etiqueta: 'Marca y modelo', valor: '${vehiculo.marca} ${vehiculo.modelo}'.trim()),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ItsFichaSeccion(vehiculoId: vehiculo.id, rutaIts: rutaItsFarmacia),
          const SizedBox(height: 16),
          OxigenoVehiculoSeccion(vehiculoId: vehiculo.id),
          const SizedBox(height: 16),
          RfEquipamientoSeccion(
            dotacion: dotacion,
            onLinea: (StockVehiculoEntity linea) =>
                mostrarLotesVehiculoSheet(context, linea, onCambio: () => cubit.cargar(vehiculo.id)),
          ),
        ],
      ),
    );
  }
}
