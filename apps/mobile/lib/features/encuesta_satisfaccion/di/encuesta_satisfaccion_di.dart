import 'package:get_it/get_it.dart';

import '../data/repositories/encuesta_satisfaccion_repository_impl.dart';
import '../domain/repositories/encuesta_satisfaccion_repository.dart';

/// Registro de dependencias de la encuesta de satisfacción del paciente
void registrarEncuestaSatisfaccion(GetIt getIt) {
  getIt.registerLazySingleton<EncuestaSatisfaccionRepository>(EncuestaSatisfaccionRepositoryImpl.new);
}
