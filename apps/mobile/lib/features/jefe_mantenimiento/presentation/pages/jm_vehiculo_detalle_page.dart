import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../cubit/jm_vehiculo_detalle_cubit.dart';
import '../widgets/jm_ficha_contenido.dart';

/// Ficha completa de un vehículo en una sola pantalla (orden de Stitch + resto de información)
class JmVehiculoDetallePage extends StatelessWidget {
  const JmVehiculoDetallePage({super.key, required this.vehiculoId});

  final String vehiculoId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<JmVehiculoDetalleCubit>(
      create: (_) => getIt<JmVehiculoDetalleCubit>()..cargar(vehiculoId),
      child: BlocBuilder<JmVehiculoDetalleCubit, JmVehiculoDetalleState>(
        builder: (BuildContext context, JmVehiculoDetalleState state) {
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
                      onReintentar: () => context.read<JmVehiculoDetalleCubit>().cargar(vehiculoId),
                      child: v == null ? const SizedBox.shrink() : JmFichaContenido(vehiculo: v, state: state),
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
