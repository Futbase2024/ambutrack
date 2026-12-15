import 'entities/importacion_cuadrante_entity.dart';

/// Error de negocio de la importación (mensaje legible de la RPC)
class ImportacionCuadranteException implements Exception {
  const ImportacionCuadranteException(this.mensaje);

  final String mensaje;

  @override
  String toString() => mensaje;
}

/// Importación del cuadrante mensual desde Excel
/// (tablas `importaciones_cuadrante`, `personal_alias_importacion` y RPC `fn_importar_cuadrante`)
abstract class ImportacionCuadranteDataSource {
  /// Códigos de turno y ausencia, alias guardados y personal de la empresa
  Future<DatosImportacionCuadrante> getDatosReferencia();

  /// Lee el cuadrante de una o dos imágenes con IA (edge function `leer-cuadrante-imagen`).
  /// No escribe nada: el resultado pasa por la vista previa.
  Future<LecturaImagenCuadranteEntity> leerImagenes(List<ImagenCuadrante> imagenes);

  /// Turnos de coordinación activos por persona en el mes (los que se sustituirán)
  Future<Map<String, int>> contarTurnosMes({required int anio, required int mes, required List<String> personalIds});

  /// Turnos activos con vehículo de esas personas entre [desde] y [hasta] (para proponer el habitual)
  Future<List<TurnoVehiculoEntity>> getTurnosConVehiculo({
    required List<String> personalIds,
    required DateTime desde,
    required DateTime hasta,
  });

  /// Graba la importación en una sola transacción
  Future<ResultadoImportacionCuadrante> importar(SolicitudImportacionCuadrante solicitud);

  /// Historial de importaciones de la empresa (más recientes primero)
  Future<List<ImportacionCuadranteEntity>> getHistorial({int limite = 50});

  /// Deshace una importación (solo la última aplicada de su mes)
  Future<void> deshacer(String importacionId);

  /// Borra del historial una importación ya deshecha
  Future<void> eliminar(String importacionId);
}
