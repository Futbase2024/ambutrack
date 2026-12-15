import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/almacen/domain/repositories/reposicion_repository.dart';
import 'package:ambutrack_web/features/itv_revisiones/presentation/bloc/itv_revision_bloc.dart';
import 'package:ambutrack_web/features/itv_revisiones/presentation/bloc/itv_revision_event.dart';
import 'package:ambutrack_web/features/mantenimiento/domain/repositories/mantenimiento_repository.dart';
import 'package:ambutrack_web/features/taller/presentation/bloc/orden_reparacion_bloc.dart';
import 'package:ambutrack_web/features/taller/presentation/bloc/orden_reparacion_event.dart';
import 'package:ambutrack_web/features/vehiculos/documentacion/presentation/bloc/documentacion_vehiculos_bloc.dart';
import 'package:ambutrack_web/features/vehiculos/documentacion/presentation/bloc/documentacion_vehiculos_event.dart';
import 'package:ambutrack_web/features/vehiculos/domain/repositories/consumo_combustible_repository.dart';
import 'package:ambutrack_web/features/vehiculos/domain/repositories/incidencia_vehiculo_repository.dart';
import 'package:ambutrack_web/features/vehiculos/domain/repositories/vehiculo_repository.dart';
import 'package:ambutrack_web/features/vehiculos/ficha/presentation/cubit/ficha_vehiculo_cubit.dart';
import 'package:ambutrack_web/features/vehiculos/ficha/presentation/pages/ficha_vehiculo_view.dart';
import 'package:ambutrack_web/features/vehiculos/presentation/bloc/vehiculos_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Ficha completa de un vehículo (`/flota/vehiculo/:vehiculoId`).
///
/// El cubit carga el vehículo, repostajes, averías, mantenimientos y oxígeno; ITV,
/// documentación y órdenes de taller llegan por sus BLoCs habituales.
/// [VehiculosBloc] solo se usa para guardar desde el formulario de edición.
class FichaVehiculoPage extends StatelessWidget {
  const FichaVehiculoPage({required this.vehiculoId, super.key});

  final String vehiculoId;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: MultiBlocProvider(
        key: ValueKey<String>(vehiculoId),
        providers: <BlocProvider<dynamic>>[
          BlocProvider<FichaVehiculoCubit>(
            create: (BuildContext _) => FichaVehiculoCubit(
              vehiculoId: vehiculoId,
              vehiculos: getIt<VehiculoRepository>(),
              consumos: getIt<ConsumoCombustibleRepository>(),
              averias: getIt<IncidenciaVehiculoRepository>(),
              mantenimientos: getIt<MantenimientoRepository>(),
              reposicion: getIt<ReposicionRepository>(),
            )..cargar(),
          ),
          BlocProvider<VehiculosBloc>(create: (BuildContext _) => getIt<VehiculosBloc>()),
          BlocProvider<ItvRevisionBloc>(
            create: (BuildContext _) => getIt<ItvRevisionBloc>()..add(const ItvRevisionLoadRequested()),
          ),
          BlocProvider<DocumentacionVehiculosBloc>(
            create: (BuildContext _) =>
                getIt<DocumentacionVehiculosBloc>()..add(const DocumentacionVehiculosLoadRequested()),
          ),
          BlocProvider<OrdenReparacionBloc>(
            create: (BuildContext _) => getIt<OrdenReparacionBloc>()..add(const OrdenReparacionLoadRequested()),
          ),
        ],
        child: const Scaffold(
          backgroundColor: AppColors.surfacePage,
          body: FichaVehiculoView(),
        ),
      ),
    );
  }
}
