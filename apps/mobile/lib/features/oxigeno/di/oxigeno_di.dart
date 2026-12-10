import 'package:get_it/get_it.dart';

import '../data/repositories/oxigeno_repository_impl.dart';
import '../domain/repositories/oxigeno_repository.dart';

/// Registro de dependencias del control de oxígeno (técnico)
void registrarOxigeno(GetIt getIt) {
  getIt.registerLazySingleton<OxigenoRepository>(OxigenoRepositoryImpl.new);
}
