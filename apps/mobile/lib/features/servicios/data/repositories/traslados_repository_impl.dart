import 'package:flutter/foundation.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import '../../../../core/services/cola_offline_service.dart';
import '../../domain/repositories/traslados_repository.dart';
import 'cambios_estado_offline.dart';

/// Implementación del repositorio de traslados
///
/// Patrón pass-through: delega al datasource sin conversiones. La única
/// excepción es el cambio de estado con cola offline ([CambiosEstadoOffline]).
class TrasladosRepositoryImpl implements TrasladosRepository {
  TrasladosRepositoryImpl({required ColaOfflineService cola})
      : this._(TrasladoDataSourceFactory.createSupabase(), cola);

  TrasladosRepositoryImpl._(this._dataSource, ColaOfflineService cola)
      : _offline = CambiosEstadoOffline(dataSource: _dataSource, cola: cola);

  final TrasladoDataSource _dataSource;
  final CambiosEstadoOffline _offline;

  @override
  Future<CambioEstadoResultado> cambiarEstadoConCola({
    required TrasladoEntity traslado,
    required EstadoTraslado nuevoEstado,
    required String idUsuario,
    UbicacionEntity? ubicacion,
    String? observaciones,
  }) {
    debugPrint('📦 [TrasladosRepository] Cambiando estado (con cola) a: ${nuevoEstado.value}');
    return _offline.cambiarEstado(
      traslado: traslado,
      nuevoEstado: nuevoEstado,
      idUsuario: idUsuario,
      ubicacion: ubicacion,
      observaciones: observaciones,
    );
  }

  @override
  Future<int> sincronizarPendientes() => _offline.sincronizar();

  @override
  int get cambiosPendientes => _offline.pendientes;

  @override
  Future<List<TrasladoEntity>> getByIdConductor(String idConductor) async {
    debugPrint('📦 [TrasladosRepository] Solicitando traslados del conductor');
    return await _dataSource.getByIdConductor(idConductor);
  }

  @override
  Future<List<TrasladoEntity>> getActivosByIdConductor(String idConductor) async {
    debugPrint('📦 [TrasladosRepository] Solicitando traslados activos del conductor');
    return await _dataSource.getActivosByIdConductor(idConductor);
  }

  @override
  Future<TrasladoEntity> getById(String id) async {
    debugPrint('📦 [TrasladosRepository] Solicitando traslado: $id');
    return await _dataSource.getById(id);
  }

  @override
  Future<List<TrasladoEntity>> getByRangoFechas({
    required DateTime fechaInicio,
    required DateTime fechaFin,
    String? idConductor,
  }) async {
    debugPrint('📦 [TrasladosRepository] Solicitando traslados por rango de fechas');
    return await _dataSource.getByRangoFechas(
      fechaInicio: fechaInicio,
      fechaFin: fechaFin,
      idConductor: idConductor,
    );
  }

  @override
  Future<List<TrasladoEntity>> getByEstado({
    required EstadoTraslado estado,
    String? idConductor,
  }) async {
    debugPrint('📦 [TrasladosRepository] Solicitando traslados por estado: ${estado.value}');
    return await _dataSource.getByEstado(
      estado: estado,
      idConductor: idConductor,
    );
  }

  @override
  Future<TrasladoEntity> cambiarEstado({
    required String idTraslado,
    required EstadoTraslado nuevoEstado,
    required String idUsuario,
    UbicacionEntity? ubicacion,
    String? observaciones,
  }) async {
    debugPrint('📦 [TrasladosRepository] Cambiando estado a: ${nuevoEstado.value}');
    return await _dataSource.cambiarEstado(
      idTraslado: idTraslado,
      nuevoEstado: nuevoEstado,
      idUsuario: idUsuario,
      ubicacion: ubicacion,
      observaciones: observaciones,
    );
  }

  @override
  Future<List<HistorialEstadoEntity>> getHistorialEstados(String idTraslado) async {
    debugPrint('📦 [TrasladosRepository] Solicitando historial de estados');
    return await _dataSource.getHistorialEstados(idTraslado);
  }

  @override
  Future<TrasladoEntity> update({
    required String id,
    required Map<String, dynamic> updates,
  }) async {
    debugPrint('📦 [TrasladosRepository] Actualizando traslado');
    return await _dataSource.update(id: id, updates: updates);
  }

  @override
  Stream<List<TrasladoEntity>> watchActivosByIdConductor(String idConductor) {
    debugPrint('📡 [TrasladosRepository] Iniciando stream de traslados activos');
    return _dataSource.watchActivosByIdConductor(idConductor);
  }

  @override
  Stream<TrasladoEntity> watchById(String id) {
    debugPrint('📡 [TrasladosRepository] Iniciando stream del traslado');
    return _dataSource.watchById(id).where((t) => t != null).cast<TrasladoEntity>();
  }

  @override
  Stream<TrasladoEventoEntity> streamEventosConductor(
    String? idConductor, {
    void Function(bool conectado, Object? error)? onEstadoCanal,
  }) {
    debugPrint('🔔 [TrasladosRepository] Iniciando stream de eventos de traslados${idConductor != null ? " para conductor: $idConductor" : ""}');
    return _dataSource.streamEventosConductor(idConductor, onEstadoCanal: onEstadoCanal);
  }

  @override
  Future<void> disposeRealtimeChannels() async {
    debugPrint('🔌 [TrasladosRepository] Cerrando canales Realtime');
    await _dataSource.disposeRealtimeChannels();
  }
}
