import 'dart:typed_data';

import '../incidencias_vehiculo/entities/incidencia_vehiculo_entity.dart';

/// Contrato de operaciones para Incidencias de Vehículos
abstract class IncidenciaVehiculoDataSource {
  /// Obtiene todas las incidencias
  Future<List<IncidenciaVehiculoEntity>> getAll();

  /// Obtiene una incidencia por ID
  Future<IncidenciaVehiculoEntity> getById(String id);

  /// Obtiene incidencias de un vehículo específico
  Future<List<IncidenciaVehiculoEntity>> getByVehiculoId(String vehiculoId);

  /// Obtiene incidencias filtradas por estado
  Future<List<IncidenciaVehiculoEntity>> getByEstado(EstadoIncidencia estado);

  /// Crea una nueva incidencia
  Future<IncidenciaVehiculoEntity> create(IncidenciaVehiculoEntity entity);

  /// Actualiza una incidencia existente
  Future<IncidenciaVehiculoEntity> update(IncidenciaVehiculoEntity entity);

  /// Elimina una incidencia
  Future<void> delete(String id);

  /// Reenvía el aviso de la avería a los gestores de flota (con push).
  /// Devuelve a cuántos gestores se avisó.
  Future<int> reenviarAviso(String id);

  /// Sube una foto de la avería al bucket privado y devuelve su ruta
  /// (`{empresaId}/{incidenciaId}/{archivo}`), que se guarda en `fotos_urls`.
  Future<String> subirFoto({
    required String empresaId,
    required String incidenciaId,
    required Uint8List bytes,
    required String fileName,
  });

  /// URL firmada temporal para ver una foto guardada en `fotos_urls`
  Future<String> getUrlFoto(String path, {int expiresInSeconds = 3600});

  /// Stream en tiempo real de incidencias de un vehículo
  Stream<List<IncidenciaVehiculoEntity>> watchByVehiculoId(String vehiculoId);
}
