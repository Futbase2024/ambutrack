import 'package:get_it/get_it.dart';

import '../data/repositories/its_repository_impl.dart';
import '../domain/repositories/its_repository.dart';
import '../presentation/cubit/its_flota_cubit.dart';
import '../presentation/cubit/its_vehiculo_cubit.dart';

/// Registro de dependencias del módulo ITS (compartido por los modos de jefatura)
void registrarIts(GetIt getIt) {
  getIt
    ..registerLazySingleton<ItsRepository>(ItsRepositoryImpl.new)
    ..registerFactory<ItsFlotaCubit>(() => ItsFlotaCubit(getIt<ItsRepository>()))
    ..registerFactory<ItsVehiculoCubit>(() => ItsVehiculoCubit(getIt<ItsRepository>()));
}
