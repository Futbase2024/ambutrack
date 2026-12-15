import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Importación del cuadrante mensual desde Excel
abstract class ImportacionCuadranteRepository {
  Future<DatosImportacionCuadrante> getDatosReferencia();

  Future<LecturaImagenCuadranteEntity> leerImagenes(List<ImagenCuadrante> imagenes);

  Future<Map<String, int>> contarTurnosMes({required int anio, required int mes, required List<String> personalIds});

  Future<List<TurnoVehiculoEntity>> getTurnosConVehiculo({
    required List<String> personalIds,
    required DateTime desde,
    required DateTime hasta,
  });

  Future<ResultadoImportacionCuadrante> importar(SolicitudImportacionCuadrante solicitud);

  Future<List<ImportacionCuadranteEntity>> getHistorial();

  Future<void> deshacer(String importacionId);

  Future<void> eliminar(String importacionId);
}
