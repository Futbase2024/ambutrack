import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/domain/repositories/control_farmacia_repository.dart';
import 'package:flutter/foundation.dart';

/// Pass-through al datasource del control de farmacia del core.
///
/// Se registra a mano en `initializeDependencies()` (sin anotación injectable).
class ControlFarmaciaRepositoryImpl implements ControlFarmaciaRepository {
  ControlFarmaciaRepositoryImpl() : _dataSource = ControlFarmaciaDataSourceFactory.createSupabase();

  final ControlFarmaciaDataSource _dataSource;

  @override
  Future<List<RevisionFarmaciaEntity>> getRevisiones() {
    debugPrint('📦 ControlFarmaciaRepository: revisiones');
    return _dataSource.getRevisiones();
  }

  @override
  Future<List<RevisionFarmaciaLineaEntity>> getLineas(String revisionId) => _dataSource.getLineas(revisionId);

  @override
  Future<List<EstadoControlFarmaciaEntity>> getEstadoActual() => _dataSource.getEstadoActual();

  @override
  Future<List<ProductoFarmaciaEntity>> getCatalogo() => _dataSource.getCatalogo();

  @override
  Future<Map<String, int>> getStockActual() => _dataSource.getStockActual();

  @override
  Future<ProductoFarmaciaEntity> crearProducto({required String nombre, required String categoria}) {
    debugPrint('📦 ControlFarmaciaRepository: crear producto $nombre');
    return _dataSource.crearProducto(nombre: nombre, categoria: categoria);
  }

  @override
  Future<LecturaControlFarmaciaEntity> leerDocumento(DocumentoControlFarmacia documento) {
    debugPrint('📦 ControlFarmaciaRepository: leer ${documento.nombre ?? documento.mediaType}');
    return _dataSource.leerDocumento(documento);
  }

  @override
  Future<ResultadoRevisionFarmacia> registrarRevision({
    required List<LineaRevisionFarmaciaInput> lineas,
    required OrigenRevisionFarmacia origen,
    String? documentoNombre,
    String? observaciones,
  }) {
    debugPrint('📦 ControlFarmaciaRepository: grabar revisión (${lineas.length} líneas)');
    return _dataSource.registrarRevision(
      lineas: lineas,
      origen: origen,
      documentoNombre: documentoNombre,
      observaciones: observaciones,
    );
  }
}
