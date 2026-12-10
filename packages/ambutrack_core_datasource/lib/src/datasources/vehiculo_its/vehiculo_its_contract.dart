import 'dart:typed_data';

import 'entities/its_estado_vehiculo_entity.dart';
import 'entities/vehiculo_its_entity.dart';

/// Error de una operación del módulo ITS (mensaje listo para mostrar)
class VehiculoItsException implements Exception {
  const VehiculoItsException(this.mensaje);

  final String mensaje;

  @override
  String toString() => mensaje;
}

/// Inspección Técnico-Sanitaria de los vehículos (`vehiculo_its`, `v_its_estado_vehiculo`).
///
/// Escritura: `admin`, `jefe_mantenimiento` y `responsable_farmacia` (RLS). Borrado: solo `admin`.
/// Una ITS caducada o desfavorable impide asignar el vehículo (salvo `admin`).
abstract class VehiculoItsDataSource {
  /// Estado de la ITS de toda la flota (vehículos que no están de baja), los más urgentes primero
  Future<List<ItsEstadoVehiculoEntity>> getEstadoFlota();

  /// Estado de la ITS de un vehículo
  Future<ItsEstadoVehiculoEntity?> getEstadoVehiculo(String vehiculoId);

  /// Historial de inspecciones de un vehículo (la más reciente primero)
  Future<List<VehiculoItsEntity>> getByVehiculo(String vehiculoId);

  /// Registra una ITS. Si `fechaVencimiento` es null, la BD la calcula con el intervalo del vehículo
  Future<VehiculoItsEntity> create(VehiculoItsEntity its);

  Future<VehiculoItsEntity> update(VehiculoItsEntity its);

  Future<void> delete(String id);

  /// Cambia el intervalo de renovación del vehículo (1–120 meses)
  Future<void> actualizarIntervalo({required String vehiculoId, required int meses});

  /// Sube el certificado al bucket privado `documentos` y devuelve su ruta
  Future<String> subirDocumento({
    required String vehiculoId,
    required Uint8List bytes,
    required String nombreFichero,
  });

  /// URL firmada (temporal) para ver el certificado
  Future<String> urlDocumento(String path, {int segundos = 600});

  /// true si el vehículo no se puede asignar en esa fecha por la ITS
  Future<bool> estaBloqueado(String vehiculoId, {DateTime? fecha});
}
