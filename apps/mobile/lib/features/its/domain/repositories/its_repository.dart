import 'dart:typed_data';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Inspección Técnico-Sanitaria (ITS) de los vehículos, compartida por los modos
/// Jefe de Mantenimiento y Responsable de Farmacia y Material
abstract class ItsRepository {
  /// Estado de la ITS de toda la flota, los más urgentes primero
  Future<List<ItsEstadoVehiculoEntity>> getEstadoFlota();

  /// Estado de la ITS de un vehículo (null si el vehículo no está en la vista)
  Future<ItsEstadoVehiculoEntity?> getEstadoVehiculo(String vehiculoId);

  /// Historial de inspecciones del vehículo (la más reciente primero)
  Future<List<VehiculoItsEntity>> getHistorial(String vehiculoId);

  /// Registra una ITS (si no trae vencimiento, la BD lo calcula con el intervalo del vehículo)
  Future<VehiculoItsEntity> create(VehiculoItsEntity its);

  Future<VehiculoItsEntity> update(VehiculoItsEntity its);

  /// Cambia el intervalo de renovación del vehículo (1–120 meses)
  Future<void> actualizarIntervalo({required String vehiculoId, required int meses});

  /// Sube el certificado (foto o PDF) y devuelve su ruta en el bucket privado
  Future<String> subirDocumento({required String vehiculoId, required Uint8List bytes, required String nombreFichero});

  /// URL firmada temporal para ver el certificado
  Future<String> urlDocumento(String path);
}
