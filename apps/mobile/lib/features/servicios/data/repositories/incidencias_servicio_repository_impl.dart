import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/services/cola_offline_service.dart';
import '../../../../core/services/sincronizacion_offline_service.dart';
import '../../domain/repositories/incidencias_servicio_repository.dart';

/// Implementación del repositorio de incidencias de servicio
///
/// Sin conexión la incidencia se guarda en la cola offline con su id (generado
/// aquí) y la RPC es idempotente: un reintento no duplica.
class IncidenciasServicioRepositoryImpl implements IncidenciasServicioRepository, ProcesadorOffline {
  IncidenciasServicioRepositoryImpl({SincronizacionOfflineService? offline})
      : _dataSource = IncidenciasTrasladoDataSourceFactory.createSupabase(),
        _offline = offline {
    _offline?.registrar(this);
  }

  static const String tipoOperacion = 'incidencia_traslado';

  final IncidenciasTrasladoDataSource _dataSource;
  final SincronizacionOfflineService? _offline;
  List<MotivoIncidenciaTrasladoEntity>? _motivos;

  @override
  String get tipo => tipoOperacion;

  @override
  Future<void> enviar(Map<String, dynamic> payload) async {
    final Object? ubicacion = payload['ubicacion'];
    await _dataSource.reportar(
      id: payload['id'] as String,
      trasladoId: payload['traslado_id'] as String,
      motivoId: payload['motivo_id'] as String,
      nota: payload['nota'] as String?,
      ubicacion: ubicacion is Map ? UbicacionEntity.fromJson(Map<String, dynamic>.from(ubicacion)) : null,
      fechaReporte: DateTime.parse(payload['fecha_reporte'] as String),
    );
  }

  @override
  Future<List<MotivoIncidenciaTrasladoEntity>> getMotivos() async {
    try {
      return _motivos = await _dataSource.getMotivos();
    } catch (e) {
      final List<MotivoIncidenciaTrasladoEntity>? cache = _motivos;
      if (cache != null) {
        debugPrint('⚠️ IncidenciasServicioRepository: motivos desde memoria ($e)');
        return cache;
      }
      rethrow;
    }
  }

  @override
  Future<bool> reportar({
    required String trasladoId,
    required MotivoIncidenciaTrasladoEntity motivo,
    String? nota,
    UbicacionEntity? ubicacion,
  }) async {
    final String id = const Uuid().v4();
    final DateTime fecha = DateTime.now();
    final String? notaLimpia = (nota?.trim().isEmpty ?? true) ? null : nota!.trim();
    final Map<String, dynamic> payload = <String, dynamic>{
      'id': id,
      'traslado_id': trasladoId,
      'motivo_id': motivo.id,
      'mensaje': motivo.mensaje,
      'nota': notaLimpia,
      'ubicacion': ubicacion?.toJson(),
      'fecha_reporte': fecha.toIso8601String(),
    };
    debugPrint('📦 IncidenciasServicioRepository: reportando "${motivo.codigo}" en $trasladoId');

    final SincronizacionOfflineService? offline = _offline;
    if (offline == null) {
      await enviar(payload);
      return false;
    }
    return offline.enviarOEncolar(
      tipo: tipoOperacion,
      clave: trasladoId,
      payload: payload,
      creadaEn: fecha,
      enviar: () => enviar(payload),
    );
  }

  @override
  Future<void> actualizar({
    required String incidenciaId,
    required MotivoIncidenciaTrasladoEntity motivo,
    String? nota,
  }) {
    debugPrint('📦 IncidenciasServicioRepository: editando $incidenciaId → "${motivo.codigo}"');
    final String? limpia = (nota?.trim().isEmpty ?? true) ? null : nota!.trim();
    return _dataSource.actualizarPorConductor(incidenciaId: incidenciaId, motivoId: motivo.id, nota: limpia);
  }

  @override
  Future<void> cerrarPorConductor(String incidenciaId) => _dataSource.cerrarPorConductor(incidenciaId);

  @override
  Future<List<IncidenciaTrasladoEntity>> getPendientes() => _dataSource.getPendientes();

  @override
  Future<List<IncidenciaTrasladoEntity>> getByTraslado(String trasladoId) => _dataSource.getByTraslado(trasladoId);

  @override
  Future<List<IncidenciaTrasladoEntity>> getByRangoFechas({required DateTime desde, required DateTime hasta}) =>
      _dataSource.getByRangoFechas(desde: desde, hasta: hasta);

  @override
  Stream<List<IncidenciaTrasladoEntity>> watchPendientes() => _dataSource.watchPendientes();

  @override
  IncidenciaEnCola? enColaPara(String trasladoId) {
    final List<OperacionPendiente> ops = _offline?.operacionesDe(tipoOperacion) ?? const <OperacionPendiente>[];
    for (final OperacionPendiente op in ops) {
      if (op.clave == trasladoId) {
        return IncidenciaEnCola(
          trasladoId: trasladoId,
          mensaje: (op.payload['mensaje'] as String?) ?? 'Incidencia',
          fecha: op.creadaEn,
        );
      }
    }
    return null;
  }
}
