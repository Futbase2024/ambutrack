import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:latlong2/latlong.dart';

/// Datos para dibujar la ruta compartida en el mapa del conductor
abstract class RutaMapaRepository {
  /// Punto guardado del domicilio de cada paciente (los que no tienen no aparecen)
  Future<Map<String, UbicacionDireccionEntity>> getPuntosPacientes(List<String> pacienteIds);

  /// Centros hospitalarios (con `coordenadas_gps`)
  Future<List<CentroHospitalarioEntity>> getCentros();

  /// Trazado por carretera que pasa por [puntos] en orden (null = no disponible)
  Future<List<LatLng>?> getTrazado(List<LatLng> puntos);
}
