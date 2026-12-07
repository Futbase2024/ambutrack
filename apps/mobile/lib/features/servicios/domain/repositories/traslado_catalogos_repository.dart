import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Catálogos que necesita el detalle del traslado (centros y tipos de ambulancia)
abstract class TrasladoCatalogosRepository {
  /// Todos los centros hospitalarios (con nombre de localidad)
  Future<List<CentroHospitalarioEntity>> getCentrosHospitalarios();

  /// Tipo de vehículo/ambulancia por ID
  Future<TipoVehiculoEntity?> getTipoVehiculo(String id);
}
