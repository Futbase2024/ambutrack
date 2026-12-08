import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Contrato del repositorio de ITV y revisiones del vehículo (solo lectura).
abstract class ItvRevisionesRepository {
  /// ITV y revisiones de un vehículo, de la más reciente a la más antigua.
  Future<List<ItvRevisionEntity>> getByVehiculo(String vehiculoId);
}
