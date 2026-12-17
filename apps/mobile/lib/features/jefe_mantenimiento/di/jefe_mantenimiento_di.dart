import 'package:get_it/get_it.dart';

import '../../responsable_farmacia/domain/repositories/rf_almacen_repository.dart';
import '../data/repositories/jm_flota_repository_impl.dart';
import '../data/repositories/jm_incidencias_repository_impl.dart';
import '../data/repositories/jm_planificacion_repository_impl.dart';
import '../domain/repositories/jm_flota_repository.dart';
import '../domain/repositories/jm_incidencias_repository.dart';
import '../domain/repositories/jm_planificacion_repository.dart';
import '../presentation/cubit/jm_flota_cubit.dart';
import '../presentation/cubit/jm_incidencia_detalle_cubit.dart';
import '../presentation/cubit/jm_incidencias_cubit.dart';
import '../presentation/cubit/jm_inicio_cubit.dart';
import '../presentation/cubit/jm_planificar_cubit.dart';
import '../presentation/cubit/jm_vehiculo_detalle_cubit.dart';
import '../presentation/cubit/jm_vencimientos_cubit.dart';

/// Registro de dependencias del modo Jefe de Mantenimiento (repositorios, blocs y cubits)
void registrarJefeMantenimiento(GetIt getIt) {
  getIt
    ..registerLazySingleton<JmIncidenciasRepository>(JmIncidenciasRepositoryImpl.new)
    ..registerLazySingleton<JmFlotaRepository>(JmFlotaRepositoryImpl.new)
    ..registerLazySingleton<JmPlanificacionRepository>(JmPlanificacionRepositoryImpl.new)
    ..registerFactory<JmPlanificarCubit>(
      () => JmPlanificarCubit(getIt<JmPlanificacionRepository>(), getIt<JmFlotaRepository>()),
    )
    ..registerFactory<JmInicioCubit>(
      () => JmInicioCubit(getIt<JmFlotaRepository>(), getIt<JmIncidenciasRepository>(), getIt<RfAlmacenRepository>()),
    )
    ..registerFactory<JmIncidenciasCubit>(
      () => JmIncidenciasCubit(getIt<JmIncidenciasRepository>(), getIt<JmFlotaRepository>()),
    )
    ..registerFactory<JmIncidenciaDetalleCubit>(
      () => JmIncidenciaDetalleCubit(getIt<JmIncidenciasRepository>(), getIt<JmFlotaRepository>()),
    )
    ..registerFactory<JmFlotaCubit>(() => JmFlotaCubit(getIt<JmFlotaRepository>(), getIt<JmIncidenciasRepository>()))
    ..registerFactory<JmVencimientosCubit>(() => JmVencimientosCubit(getIt<JmFlotaRepository>()))
    ..registerFactory<JmVehiculoDetalleCubit>(
      () => JmVehiculoDetalleCubit(getIt<JmFlotaRepository>(), getIt<JmIncidenciasRepository>()),
    );
}
