import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/taller/domain/repositories/repuesto_taller_repository.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/foundation.dart';

/// Repositorio del catálogo de repuestos del taller (pass-through al datasource).
///
/// Se registra a mano en `initializeDependencies()` (sin build_runner).
class RepuestoTallerRepositoryImpl implements RepuestoTallerRepository {
  RepuestoTallerRepositoryImpl() : _dataSource = RepuestosTallerDataSourceFactory.createSupabase();

  final RepuestosTallerDataSource _dataSource;

  Future<Either<Exception, T>> _run<T>(String accion, Future<T> Function() op) async {
    try {
      debugPrint('📦 RepuestoTallerRepository: $accion...');
      return Right<Exception, T>(await op());
    } catch (e) {
      debugPrint('❌ RepuestoTallerRepository: error al $accion: $e');
      return Left<Exception, T>(e is Exception ? e : Exception(e.toString()));
    }
  }

  @override
  Future<Either<Exception, List<RepuestoTallerEntity>>> getAll() =>
      _run<List<RepuestoTallerEntity>>('obtener repuestos', _dataSource.getAll);

  @override
  Future<Either<Exception, RepuestoTallerEntity>> create(RepuestoTallerEntity entity) =>
      _run<RepuestoTallerEntity>('crear repuesto', () => _dataSource.create(entity));

  @override
  Future<Either<Exception, RepuestoTallerEntity>> update(RepuestoTallerEntity entity) =>
      _run<RepuestoTallerEntity>('actualizar repuesto', () => _dataSource.update(entity));

  @override
  Future<Either<Exception, void>> delete(String id) =>
      _run<void>('eliminar repuesto', () => _dataSource.delete(id));
}
