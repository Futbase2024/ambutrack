import 'entities/ubicacion_direccion_entity.dart';

/// Punto en el mapa del domicilio de los pacientes y de los centros hospitalarios.
///
/// Es la única vía para escribir esas coordenadas: el guardado normal de la
/// ficha no las toca, así editar otros datos nunca las borra. Si cambia la
/// dirección, la BD borra el punto (trigger) y hay que volver a ubicarla.
abstract class UbicacionesDireccionDataSource {
  Future<UbicacionDireccionEntity?> getPaciente(String pacienteId);

  /// Puntos guardados de varios pacientes (los que no tienen punto no aparecen)
  Future<Map<String, UbicacionDireccionEntity>> getPacientes(List<String> pacienteIds);

  /// [ubicacion] null = quitar el punto
  Future<void> guardarPaciente(String pacienteId, UbicacionDireccionEntity? ubicacion);

  Future<UbicacionDireccionEntity?> getCentro(String centroId);

  /// [ubicacion] null = quitar el punto
  Future<void> guardarCentro(String centroId, UbicacionDireccionEntity? ubicacion);
}
