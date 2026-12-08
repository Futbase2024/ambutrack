import 'dart:typed_data';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Contrato del repositorio de incidencias del vehículo.
abstract class IncidenciasRepository {
  /// Obtener todas las incidencias.
  Future<List<IncidenciaVehiculoEntity>> getAll();

  /// Obtener incidencia por ID.
  Future<IncidenciaVehiculoEntity> getById(String id);

  /// Obtener incidencias de un vehículo específico.
  Future<List<IncidenciaVehiculoEntity>> getByVehiculoId(String vehiculoId);

  /// Obtener incidencias por estado.
  Future<List<IncidenciaVehiculoEntity>> getByEstado(EstadoIncidencia estado);

  /// Crear una nueva incidencia.
  Future<IncidenciaVehiculoEntity> create(IncidenciaVehiculoEntity incidencia);

  /// Incidencias guardadas sin conexión que aún no se han enviado
  int get pendientesDeEnvio;

  /// Actualizar una incidencia existente.
  Future<IncidenciaVehiculoEntity> update(IncidenciaVehiculoEntity incidencia);

  /// Eliminar una incidencia.
  Future<void> delete(String id);

  /// Sube una foto de la avería y devuelve su ruta en Storage.
  Future<String> subirFoto({
    required String empresaId,
    required String incidenciaId,
    required Uint8List bytes,
    required String fileName,
  });

  /// Observar incidencias de un vehículo en tiempo real.
  Stream<List<IncidenciaVehiculoEntity>> watchByVehiculoId(String vehiculoId);
}
