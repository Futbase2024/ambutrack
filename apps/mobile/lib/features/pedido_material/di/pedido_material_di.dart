import 'package:get_it/get_it.dart';

import '../data/repositories/pedido_material_repository_impl.dart';
import '../domain/repositories/pedido_material_repository.dart';

/// Registro de dependencias del pedido de material (técnico)
void registrarPedidoMaterial(GetIt getIt) {
  getIt.registerLazySingleton<PedidoMaterialRepository>(PedidoMaterialRepositoryImpl.new);
}
