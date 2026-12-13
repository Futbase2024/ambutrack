import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Flota, posiciones GPS y personal para el modo Tráfico
abstract class JtRecursosRepository {
  /// Vehículos de la empresa
  Future<List<VehiculoEntity>> getVehiculos();

  /// Última posición de cada vehículo (últimos 7 días)
  Future<List<UbicacionVehiculoEntity>> getUltimasUbicaciones();

  /// Personal activo (para mostrar el nombre del conductor)
  Future<List<TPersonalEntity>> getPersonalActivo();

  /// Ficha de personal por ID
  Future<TPersonalEntity?> getPersonal(String id);

  /// Técnicos con turno en curso o que empieza en breve
  Future<List<TecnicoEnTurnoEntity>> getTecnicosEnTurno(DateTime ahora);
}
