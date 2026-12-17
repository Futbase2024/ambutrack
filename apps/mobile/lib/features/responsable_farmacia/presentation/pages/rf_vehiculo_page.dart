import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../../../its/presentation/cubit/its_vehiculo_cubit.dart';
import '../cubit/rf_vehiculo_cubit.dart';
import '../utils/rf_estado_vehiculo.dart';
import '../widgets/rf_lotes_vehiculo_sheet.dart';
import '../widgets/rf_vehiculo_secciones.dart';

/// Ficha sanitaria de un vehículo: botellas de oxígeno, dotación (lotes) e ITS
class RfVehiculoPage extends StatelessWidget {
  const RfVehiculoPage({super.key, required this.vehiculoId});

  final String vehiculoId;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: <BlocProvider<dynamic>>[
        BlocProvider<RfVehiculoCubit>(create: (_) => getIt<RfVehiculoCubit>()..cargar(vehiculoId)),
        BlocProvider<ItsVehiculoCubit>(create: (_) => getIt<ItsVehiculoCubit>()..cargar(vehiculoId)),
      ],
      child: _RfVehiculoView(vehiculoId: vehiculoId),
    );
  }
}

class _RfVehiculoView extends StatelessWidget {
  const _RfVehiculoView({required this.vehiculoId});

  final String vehiculoId;

  @override
  Widget build(BuildContext context) {
    final RfVehiculoState state = context.watch<RfVehiculoCubit>().state;
    final ItsEstadoVehiculoEntity? its = context.select((ItsVehiculoCubit c) => c.state.estado);
    final VehiculoEntity? v = state.vehiculo;
    final AppBadgeEstilo? badge = v == null
        ? null
        : RfEstadoVehiculo(vehiculo: v, dotacion: state.dotacion, botellas: state.botellas, its: its).badge;
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: <Widget>[
          AppCabecera(
            titulo: v == null ? 'Vehículo' : etiquetaVehiculo(v),
            acciones: <Widget>[
              if (badge != null)
                Padding(padding: const EdgeInsets.only(right: 8), child: AppBadgeEstado(estilo: badge)),
            ],
          ),
          Expanded(
            child: SafeArea(
              top: false,
              child: JefaturaCargaView(
                carga: state.carga,
                error: state.error,
                onReintentar: () => context.read<RfVehiculoCubit>().cargar(vehiculoId),
                child: v == null ? const SizedBox.shrink() : _Contenido(state: state),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido({required this.state});

  final RfVehiculoState state;

  @override
  Widget build(BuildContext context) {
    final RfVehiculoCubit cubit = context.read<RfVehiculoCubit>();
    final String id = state.vehiculo!.id;
    return RefreshIndicator(
      onRefresh: () => Future.wait<void>(<Future<void>>[
        cubit.cargar(id),
        context.read<ItsVehiculoCubit>().cargar(id),
      ]),
      color: AppColors.primary,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: <Widget>[
          RfBotellasSeccion(botellas: state.botellas, procesando: state.procesando),
          const SizedBox(height: 24),
          RfDotacionSeccion(
            dotacion: state.dotacion,
            onLinea: (StockVehiculoEntity linea) =>
                mostrarLotesVehiculoSheet(context, linea, onCambio: () => cubit.cargar(id)),
          ),
          const SizedBox(height: 24),
          RfItsSeccion(vehiculoId: id),
        ],
      ),
    );
  }
}
