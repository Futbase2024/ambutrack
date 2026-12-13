import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Traslados del día vistos por tráfico/coordinación
abstract class JtTrasladosRepository {
  /// Traslados con fecha [fecha], ordenados por hora programada
  Future<List<TrasladoEntity>> getByFecha(DateTime fecha);

  /// Traslado por ID (con paciente y motivo embebidos)
  Future<TrasladoEntity> getById(String id);

  /// Historial de cambios de estado (más reciente primero)
  Future<List<HistorialEstadoEntity>> getHistorial(String id);

  /// Asigna conductor y vehículo (pasa a "asignado")
  Future<TrasladoEntity> asignar({
    required String id,
    required String idConductor,
    required String idVehiculo,
    required String matriculaVehiculo,
  });

  /// Quita conductor y vehículo (vuelve a "pendiente")
  Future<TrasladoEntity> desasignar(String id);

  /// Cancela el traslado con un motivo
  Future<TrasladoEntity> cancelar({required String id, required String motivo, required String usuarioId});
}
