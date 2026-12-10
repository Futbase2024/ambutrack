import 'entities/repuesto_taller_entity.dart';

/// Contrato del datasource del catálogo de repuestos del taller
abstract class RepuestosTallerDataSource {
  Future<List<RepuestoTallerEntity>> getAll();
  Future<RepuestoTallerEntity> create(RepuestoTallerEntity entity);
  Future<RepuestoTallerEntity> update(RepuestoTallerEntity entity);
  Future<void> delete(String id);
}
