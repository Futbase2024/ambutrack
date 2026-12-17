import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';

import '../../domain/repositories/rf_reposicion_repository.dart';

/// Pass-through al datasource de reposición del core (y al de almacenes para la devolución)
class RfReposicionRepositoryImpl implements RfReposicionRepository {
  RfReposicionRepositoryImpl()
    : _reposicion = ReposicionDataSourceFactory.createSupabase(),
      _almacenes = AlmacenDataSourceFactory.createSupabase();

  final ReposicionDataSource _reposicion;
  final AlmacenDataSource _almacenes;

  @override
  Future<List<SolicitudReposicionEntity>> getSolicitudes({EstadoSolicitudReposicion? estado}) =>
      _reposicion.getSolicitudes(estado: estado);

  @override
  Future<void> preparar({
    required String solicitudId,
    required String stockId,
    required int cantidad,
    String? motivoNoFefo,
    bool retirarCaducado = true,
  }) {
    debugPrint('📦 [RfReposicionRepository] Preparando solicitud $solicitudId desde $stockId');
    return _reposicion.preparar(
      solicitudId: solicitudId,
      stockId: stockId,
      cantidad: cantidad,
      motivoNoFefo: motivoNoFefo,
      retirarCaducado: retirarCaducado,
    );
  }

  @override
  Future<void> entregar(String solicitudId) {
    debugPrint('📦 [RfReposicionRepository] Entregando solicitud $solicitudId');
    return _reposicion.entregar(solicitudId);
  }

  @override
  Future<void> cambiarBotella({
    required String stockVehiculoId,
    required int posicion,
    required String stockId,
    String? motivoNoFefo,
  }) {
    debugPrint('📦 [RfReposicionRepository] Cambiando botella $stockVehiculoId#$posicion');
    return _reposicion.cambiarBotella(
      stockVehiculoId: stockVehiculoId,
      posicion: posicion,
      stockId: stockId,
      motivoNoFefo: motivoNoFefo,
    );
  }

  @override
  Future<List<LoteAlmacenEntity>> getLotesAlmacen(String productoId) => _reposicion.getLotesAlmacen(productoId);

  @override
  Future<void> servir({
    required String solicitudId,
    required String stockId,
    required int cantidad,
    String? motivoNoFefo,
    bool retirarCaducado = true,
  }) {
    debugPrint('📦 [RfReposicionRepository] Sirviendo solicitud $solicitudId desde $stockId');
    return _reposicion.servir(
      solicitudId: solicitudId,
      stockId: stockId,
      cantidad: cantidad,
      motivoNoFefo: motivoNoFefo,
      retirarCaducado: retirarCaducado,
    );
  }

  @override
  Future<void> rechazar({required String solicitudId, required String motivo}) =>
      _reposicion.rechazar(solicitudId: solicitudId, motivo: motivo);

  @override
  Future<void> atenderSinAlmacen({required String solicitudId, required String nota}) {
    debugPrint('📦 [RfReposicionRepository] Atendiendo sin almacén la solicitud $solicitudId');
    return _reposicion.atenderSinAlmacen(solicitudId: solicitudId, nota: nota);
  }

  @override
  Future<void> transferir({
    required String stockId,
    required String vehiculoId,
    required int cantidad,
    String? motivoNoFefo,
  }) => _reposicion.transferirLote(
    stockId: stockId,
    vehiculoId: vehiculoId,
    cantidad: cantidad,
    motivo: 'Transferencia desde la app (responsable de farmacia)',
    motivoNoFefo: motivoNoFefo,
  );

  @override
  Future<List<LoteVehiculoEntity>> getLotesLinea(String stockVehiculoId) => _reposicion.getLotesLinea(stockVehiculoId);

  @override
  Future<void> reponer({required String loteId, required String stockId, int? cantidad, String? motivoNoFefo}) =>
      _reposicion.reponerLote(loteId: loteId, stockId: stockId, cantidad: cantidad, motivoNoFefo: motivoNoFefo);

  @override
  Future<void> devolver({required String loteId, required int cantidad, String? motivo}) async {
    final AlmacenEntity? base = await _almacenes.getBaseCentral();
    if (base == null) {
      throw const ReposicionException('No hay almacén central al que devolver el material.');
    }
    debugPrint('📦 [RfReposicionRepository] Devolviendo $cantidad del lote $loteId a ${base.nombre}');
    await _reposicion.devolverAAlmacen(loteId: loteId, almacenId: base.id, cantidad: cantidad, motivo: motivo);
  }

  @override
  Future<void> traspasar({
    required String loteId,
    required String vehiculoDestinoId,
    required int cantidad,
    String? motivo,
  }) {
    debugPrint('📦 [RfReposicionRepository] Traspasando $cantidad del lote $loteId al vehículo $vehiculoDestinoId');
    return _reposicion.transferirEntreVehiculos(
      loteId: loteId,
      vehiculoDestinoId: vehiculoDestinoId,
      cantidad: cantidad,
      motivo: motivo,
    );
  }

  @override
  Future<void> baja({required String loteId, int? cantidad, String? motivo}) =>
      _reposicion.bajaLote(loteId: loteId, cantidad: cantidad, motivo: motivo);
}
