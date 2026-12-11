import 'package:get_it/get_it.dart';

import '../data/repositories/consumo_material_repository_impl.dart';
import '../domain/repositories/consumo_material_repository.dart';

/// Registro de dependencias del material usado en servicios
void registrarConsumoMaterial(GetIt getIt) {
  getIt.registerLazySingleton<ConsumoMaterialRepository>(ConsumoMaterialRepositoryImpl.new);
}
