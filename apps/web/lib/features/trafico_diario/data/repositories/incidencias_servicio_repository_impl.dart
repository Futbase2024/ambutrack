import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/trafico_diario/domain/repositories/incidencias_servicio_repository.dart';
import 'package:flutter/foundation.dart';

/// Pass-through al datasource core de incidencias de servicio
class IncidenciasServicioRepositoryImpl implements IncidenciasServicioRepository {
  IncidenciasServicioRepositoryImpl() : _dataSource = IncidenciasTrasladoDataSourceFactory.createSupabase();

  final IncidenciasTrasladoDataSource _dataSource;

  @override
  Future<List<IncidenciaTrasladoEntity>> getPendientes() async {
    debugPrint('📦 IncidenciasServicioRepository: pendientes');
    return _dataSource.getPendientes();
  }

  @override
  Stream<List<IncidenciaTrasladoEntity>> watchPendientes() => _dataSource.watchPendientes();

  @override
  Future<List<IncidenciaTrasladoEntity>> getByRangoFechas({required DateTime desde, required DateTime hasta}) =>
      _dataSource.getByRangoFechas(desde: desde, hasta: hasta);

  @override
  Future<List<IncidenciaTrasladoEntity>> getByTraslado(String trasladoId) {
    debugPrint('📦 IncidenciasServicioRepository: historial de $trasladoId');
    return _dataSource.getByTraslado(trasladoId);
  }

  @override
  Future<void> resolver({
    required String incidenciaId,
    required ResolucionIncidenciaTraslado resolucion,
    String? mensaje,
    bool incluirVuelta = false,
    String? nuevaHora,
  }) {
    debugPrint('📦 IncidenciasServicioRepository: resolver $incidenciaId → ${resolucion.value}');
    return _dataSource.resolver(
      incidenciaId: incidenciaId,
      resolucion: resolucion,
      mensaje: mensaje,
      incluirVuelta: incluirVuelta,
      nuevaHora: nuevaHora,
    );
  }

  @override
  Future<String> registrarPorCoordinacion({
    required String id,
    required String trasladoId,
    required String motivoId,
    String? nota,
  }) {
    debugPrint('📦 IncidenciasServicioRepository: coordinación registra en $trasladoId');
    return _dataSource.registrarPorCoordinacion(id: id, trasladoId: trasladoId, motivoId: motivoId, nota: nota);
  }

  @override
  Future<void> marcarComoError({required String incidenciaId, String? motivo}) {
    debugPrint('📦 IncidenciasServicioRepository: $incidenciaId registrada por error');
    return _dataSource.marcarComoError(incidenciaId: incidenciaId, motivo: motivo);
  }

  @override
  Future<void> actualizarPorCoordinacion({required String incidenciaId, required String motivoId, String? nota}) {
    debugPrint('📦 IncidenciasServicioRepository: coordinación edita $incidenciaId');
    return _dataSource.actualizarPorCoordinacion(incidenciaId: incidenciaId, motivoId: motivoId, nota: nota);
  }

  @override
  Future<({int restaurados, int omitidos})> revertir({required String incidenciaId, String? motivo}) {
    debugPrint('📦 IncidenciasServicioRepository: revertir $incidenciaId');
    return _dataSource.revertir(incidenciaId: incidenciaId, motivo: motivo);
  }

  @override
  Future<List<MotivoIncidenciaTrasladoEntity>> getMotivos() => _dataSource.getMotivos(soloActivos: false);

  @override
  Future<MotivoIncidenciaTrasladoEntity> createMotivo(MotivoIncidenciaTrasladoEntity motivo) =>
      _dataSource.createMotivo(motivo);

  @override
  Future<MotivoIncidenciaTrasladoEntity> updateMotivo(MotivoIncidenciaTrasladoEntity motivo) =>
      _dataSource.updateMotivo(motivo);

  @override
  Future<void> deleteMotivo(String id) => _dataSource.deleteMotivo(id);
}
