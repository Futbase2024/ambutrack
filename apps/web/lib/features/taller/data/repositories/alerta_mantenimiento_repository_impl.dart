import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/taller/domain/repositories/alerta_mantenimiento_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

/// Implementación pass-through del repositorio de alertas de mantenimiento
@LazySingleton(as: AlertaMantenimientoRepository)
class AlertaMantenimientoRepositoryImpl implements AlertaMantenimientoRepository {
  AlertaMantenimientoRepositoryImpl() : _dataSource = AlertasMantenimientoDataSourceFactory.createSupabase();

  final AlertasMantenimientoDataSource _dataSource;

  @override
  Future<void> refrescar() {
    debugPrint('📦 AlertaMantenimientoRepository: Recalculando alertas');
    return _dataSource.refrescar();
  }

  @override
  Future<List<AlertaMantenimientoEntity>> getAll({DateTime? resueltasDesde}) {
    debugPrint('📦 AlertaMantenimientoRepository: Solicitando alertas');
    return _dataSource.getAll(resueltasDesde: resueltasDesde);
  }

  @override
  Future<void> marcarVista(String id) => _dataSource.marcarVista(id);

  @override
  Future<void> posponer(String id, DateTime hasta, {String? nota}) => _dataSource.posponer(id, hasta, nota: nota);

  @override
  Future<void> reactivar(String id) => _dataSource.reactivar(id);

  @override
  Future<void> guardarNota(String id, String? nota) => _dataSource.guardarNota(id, nota);
}
