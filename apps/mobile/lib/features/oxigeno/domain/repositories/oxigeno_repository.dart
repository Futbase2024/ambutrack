import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Nivel de las botellas de oxígeno de la ambulancia
abstract class OxigenoRepository {
  /// Botellas del vehículo con su última lectura
  Future<List<BotellaOxigenoEntity>> getBotellas(String vehiculoId);

  /// Guarda niveles; las botellas bajas generan solicitud de reposición
  Future<ResultadoLecturasOxigeno> registrar({required String vehiculoId, required List<LecturaOxigeno> lecturas});
}
