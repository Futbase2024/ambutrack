import 'dart:typed_data';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Contrato del repositorio de ITS (Inspección Técnico-Sanitaria).
///
/// La implementación es un pass-through al datasource del core.
abstract class ItsRepository {
  /// Estado de la ITS de toda la flota (los más urgentes primero)
  Future<List<ItsEstadoVehiculoEntity>> getEstadoFlota();

  /// Estado de la ITS de un vehículo
  Future<ItsEstadoVehiculoEntity?> getEstadoVehiculo(String vehiculoId);

  /// Historial de inspecciones de un vehículo (la más reciente primero)
  Future<List<VehiculoItsEntity>> getByVehiculo(String vehiculoId);

  Future<VehiculoItsEntity> create(VehiculoItsEntity its);

  Future<VehiculoItsEntity> update(VehiculoItsEntity its);

  /// Solo administración (RLS)
  Future<void> delete(String id);

  /// Cambia el intervalo de renovación del vehículo (1–120 meses)
  Future<void> actualizarIntervalo({required String vehiculoId, required int meses});

  /// Sube el certificado y devuelve su ruta en el bucket privado
  Future<String> subirDocumento({required String vehiculoId, required Uint8List bytes, required String nombreFichero});

  /// URL firmada temporal del certificado
  Future<String> urlDocumento(String path);

  /// true si el vehículo no se puede asignar en [fecha] por la ITS
  Future<bool> estaBloqueado(String vehiculoId, {DateTime? fecha});
}
