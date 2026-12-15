import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/domain/repositories/importacion_cuadrante_repository.dart';
import 'package:flutter/foundation.dart';

/// Pass-through al datasource de importación del cuadrante del core.
///
/// Se registra a mano en `initializeDependencies()` (sin anotación injectable).
class ImportacionCuadranteRepositoryImpl implements ImportacionCuadranteRepository {
  ImportacionCuadranteRepositoryImpl() : _dataSource = ImportacionCuadranteDataSourceFactory.createSupabase();

  final ImportacionCuadranteDataSource _dataSource;

  @override
  Future<DatosImportacionCuadrante> getDatosReferencia() {
    debugPrint('📦 ImportacionCuadranteRepository: datos de referencia');
    return _dataSource.getDatosReferencia();
  }

  @override
  Future<LecturaImagenCuadranteEntity> leerImagenes(List<ImagenCuadrante> imagenes) {
    debugPrint('📦 ImportacionCuadranteRepository: leer ${imagenes.length} imagen(es)');
    return _dataSource.leerImagenes(imagenes);
  }

  @override
  Future<Map<String, int>> contarTurnosMes({required int anio, required int mes, required List<String> personalIds}) {
    return _dataSource.contarTurnosMes(anio: anio, mes: mes, personalIds: personalIds);
  }

  @override
  Future<List<TurnoVehiculoEntity>> getTurnosConVehiculo({
    required List<String> personalIds,
    required DateTime desde,
    required DateTime hasta,
  }) {
    debugPrint('📦 ImportacionCuadranteRepository: vehículos de ${personalIds.length} personas');
    return _dataSource.getTurnosConVehiculo(personalIds: personalIds, desde: desde, hasta: hasta);
  }

  @override
  Future<ResultadoImportacionCuadrante> importar(SolicitudImportacionCuadrante solicitud) {
    debugPrint('📦 ImportacionCuadranteRepository: importar ${solicitud.mes}/${solicitud.anio}');
    return _dataSource.importar(solicitud);
  }

  @override
  Future<List<ImportacionCuadranteEntity>> getHistorial() => _dataSource.getHistorial();

  @override
  Future<void> deshacer(String importacionId) {
    debugPrint('📦 ImportacionCuadranteRepository: deshacer $importacionId');
    return _dataSource.deshacer(importacionId);
  }

  @override
  Future<void> eliminar(String importacionId) {
    debugPrint('📦 ImportacionCuadranteRepository: eliminar $importacionId');
    return _dataSource.eliminar(importacionId);
  }
}
