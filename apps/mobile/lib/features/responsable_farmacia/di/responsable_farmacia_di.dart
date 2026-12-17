import 'package:get_it/get_it.dart';

import '../../its/domain/repositories/its_repository.dart';
import '../data/repositories/rf_almacen_repository_impl.dart';
import '../data/repositories/rf_flota_repository_impl.dart';
import '../data/repositories/rf_reposicion_repository_impl.dart';
import '../domain/repositories/rf_almacen_repository.dart';
import '../domain/repositories/rf_flota_repository.dart';
import '../domain/repositories/rf_reposicion_repository.dart';
import '../presentation/cubit/rf_almacen_cubit.dart';
import '../presentation/cubit/rf_flota_cubit.dart';
import '../presentation/cubit/rf_inicio_cubit.dart';
import '../presentation/cubit/rf_solicitudes_cubit.dart';
import '../presentation/cubit/rf_vehiculo_cubit.dart';

/// Registro de dependencias del modo Responsable de Farmacia y Material.
///
/// Requiere el módulo ITS registrado antes (`registrarIts`).
void registrarResponsableFarmacia(GetIt getIt) {
  getIt
    ..registerLazySingleton<RfAlmacenRepository>(RfAlmacenRepositoryImpl.new)
    ..registerLazySingleton<RfReposicionRepository>(RfReposicionRepositoryImpl.new)
    ..registerLazySingleton<RfFlotaRepository>(RfFlotaRepositoryImpl.new)
    ..registerFactory<RfInicioCubit>(
      () => RfInicioCubit(getIt<RfAlmacenRepository>(), getIt<RfFlotaRepository>(), getIt<ItsRepository>()),
    )
    ..registerFactory<RfSolicitudesCubit>(
      () => RfSolicitudesCubit(getIt<RfReposicionRepository>(), getIt<RfAlmacenRepository>()),
    )
    ..registerFactory<RfAlmacenCubit>(
      () => RfAlmacenCubit(getIt<RfAlmacenRepository>(), getIt<RfFlotaRepository>(), getIt<RfReposicionRepository>()),
    )
    ..registerFactory<RfFlotaCubit>(() => RfFlotaCubit(getIt<RfFlotaRepository>(), getIt<ItsRepository>()))
    ..registerFactory<RfVehiculoCubit>(
      () => RfVehiculoCubit(getIt<RfFlotaRepository>(), getIt<RfReposicionRepository>()),
    );
}
