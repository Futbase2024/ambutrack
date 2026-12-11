import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';

import '../../domain/repositories/consumo_material_repository.dart';

/// Pass-through a los datasources de equipamiento y reposición del core
class ConsumoMaterialRepositoryImpl implements ConsumoMaterialRepository {
  ConsumoMaterialRepositoryImpl()
    : _equipamiento = EquipamientoVehiculoDataSourceFactory.createSupabase(),
      _reposicion = ReposicionDataSourceFactory.createSupabase();

  final EquipamientoVehiculoDataSource _equipamiento;
  final ReposicionDataSource _reposicion;

  @override
  Future<List<StockVehiculoEntity>> getDotacion(String vehiculoId) => _equipamiento.getDotacion(vehiculoId);

  @override
  Future<List<ConsumoMaterialEntity>> getConsumo(String trasladoId) => _reposicion.getConsumoTraslado(trasladoId);

  @override
  Future<ResultadoConsumoServicio> registrar({
    required String trasladoId,
    required List<LineaConsumoServicio> lineas,
    required bool pedirReposicion,
    String? observaciones,
  }) {
    debugPrint('📦 [ConsumoMaterialRepository] ${lineas.length} líneas en el traslado $trasladoId');
    return _reposicion.consumirMaterialServicio(
      trasladoId: trasladoId,
      lineas: lineas,
      pedirReposicion: pedirReposicion,
      observaciones: observaciones,
    );
  }
}
