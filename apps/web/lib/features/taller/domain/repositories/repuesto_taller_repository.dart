import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:dartz/dartz.dart';

/// Contrato del repositorio del catálogo de repuestos del taller
abstract class RepuestoTallerRepository {
  Future<Either<Exception, List<RepuestoTallerEntity>>> getAll();
  Future<Either<Exception, RepuestoTallerEntity>> create(RepuestoTallerEntity entity);
  Future<Either<Exception, RepuestoTallerEntity>> update(RepuestoTallerEntity entity);
  Future<Either<Exception, void>> delete(String id);
}
