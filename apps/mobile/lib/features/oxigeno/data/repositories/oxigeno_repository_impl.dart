import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';

import '../../domain/repositories/oxigeno_repository.dart';

/// Pass-through al datasource de reposición del core
class OxigenoRepositoryImpl implements OxigenoRepository {
  OxigenoRepositoryImpl() : _dataSource = ReposicionDataSourceFactory.createSupabase();

  final ReposicionDataSource _dataSource;

  @override
  Future<List<BotellaOxigenoEntity>> getBotellas(String vehiculoId) {
    debugPrint('🫁 [OxigenoRepository] Botellas de $vehiculoId');
    return _dataSource.getEstadoOxigeno(vehiculoId);
  }

  @override
  Future<ResultadoLecturasOxigeno> registrar({required String vehiculoId, required List<LecturaOxigeno> lecturas}) {
    debugPrint('🫁 [OxigenoRepository] Registrando ${lecturas.length} lecturas');
    return _dataSource.registrarOxigeno(vehiculoId: vehiculoId, lecturas: lecturas);
  }
}
