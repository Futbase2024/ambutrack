import 'package:get_it/get_it.dart';

import '../data/repositories/jt_incidencias_repository_impl.dart';
import '../data/repositories/jt_recursos_repository_impl.dart';
import '../data/repositories/jt_traslados_repository_impl.dart';
import '../domain/repositories/jt_incidencias_repository.dart';
import '../domain/repositories/jt_recursos_repository.dart';
import '../domain/repositories/jt_traslados_repository.dart';
import '../presentation/cubit/jt_asignar_cubit.dart';
import '../presentation/cubit/jt_flota_cubit.dart';
import '../presentation/cubit/jt_incidencias_cubit.dart';
import '../presentation/cubit/jt_inicio_cubit.dart';
import '../presentation/cubit/jt_traslado_detalle_cubit.dart';
import '../presentation/cubit/jt_traslados_cubit.dart';

/// Registro de dependencias del modo Tráfico (repositorios y cubits)
void registrarJefeTrafico(GetIt getIt) {
  getIt
    ..registerLazySingleton<JtTrasladosRepository>(JtTrasladosRepositoryImpl.new)
    ..registerLazySingleton<JtRecursosRepository>(JtRecursosRepositoryImpl.new)
    ..registerLazySingleton<JtIncidenciasRepository>(JtIncidenciasRepositoryImpl.new)
    ..registerFactory<JtInicioCubit>(
      () => JtInicioCubit(
        getIt<JtTrasladosRepository>(),
        getIt<JtIncidenciasRepository>(),
        getIt<JtRecursosRepository>(),
      ),
    )
    ..registerFactory<JtTrasladosCubit>(
      () => JtTrasladosCubit(getIt<JtTrasladosRepository>(), getIt<JtRecursosRepository>()),
    )
    ..registerFactory<JtTrasladoDetalleCubit>(
      () => JtTrasladoDetalleCubit(
        getIt<JtTrasladosRepository>(),
        getIt<JtIncidenciasRepository>(),
        getIt<JtRecursosRepository>(),
      ),
    )
    ..registerFactory<JtAsignarCubit>(() => JtAsignarCubit(getIt<JtRecursosRepository>()))
    ..registerFactory<JtFlotaCubit>(() => JtFlotaCubit(getIt<JtRecursosRepository>(), getIt<JtTrasladosRepository>()))
    ..registerFactory<JtIncidenciasCubit>(() => JtIncidenciasCubit(getIt<JtIncidenciasRepository>()));
}
