import 'dart:async';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/services/cola_offline_service.dart';
import '../../domain/repositories/incidencias_servicio_repository.dart';

/// Incidencia pendiente de UN traslado (la que se pinta en el detalle)
class IncidenciaServicioState extends Equatable {
  const IncidenciaServicioState({
    this.pendiente,
    this.enCola,
    this.resueltas = const <IncidenciaTrasladoEntity>[],
  });

  /// Incidencia en el servidor esperando a coordinación (abierta o atendida)
  final IncidenciaTrasladoEntity? pendiente;

  /// Incidencia guardada sin conexión, aún sin enviar
  final IncidenciaEnCola? enCola;

  /// Incidencias ya cerradas del traslado (historial de solo lectura)
  final List<IncidenciaTrasladoEntity> resueltas;

  bool get hayIncidencia => pendiente != null || enCola != null;

  @override
  List<Object?> get props => <Object?>[pendiente, enCola, resueltas];
}

/// Reporta incidencias del traslado y sigue la respuesta de coordinación
class IncidenciaServicioCubit extends Cubit<IncidenciaServicioState> {
  IncidenciaServicioCubit(this._repository, this._cola) : super(const IncidenciaServicioState());

  final IncidenciasServicioRepository _repository;
  final ColaOfflineService _cola;
  StreamSubscription<List<IncidenciaTrasladoEntity>>? _sub;
  String? _trasladoId;
  IncidenciaTrasladoEntity? _pendiente;
  List<IncidenciaTrasladoEntity> _resueltas = const <IncidenciaTrasladoEntity>[];

  void iniciar(String trasladoId) {
    if (_trasladoId != null) return;
    _trasladoId = trasladoId;
    _cola.addListener(_emitir);
    _sub = _repository.watchPendientes().listen(
      _aplicar,
      onError: (Object e) => debugPrint('⚠️ [IncidenciaServicioCubit] Realtime: $e'),
    );
    _emitir();
    unawaited(_cargarResueltas());
    // Se precargan para poder reportar después aunque se pierda la cobertura
    unawaited(_repository.getMotivos().then((_) {}, onError: (Object e) {
      debugPrint('⚠️ [IncidenciaServicioCubit] Motivos: $e');
    }));
  }

  Future<List<MotivoIncidenciaTrasladoEntity>> motivos() => _repository.getMotivos();

  /// Devuelve `true` si se guardó sin conexión
  Future<bool> reportar({
    required MotivoIncidenciaTrasladoEntity motivo,
    String? nota,
    UbicacionEntity? ubicacion,
  }) async {
    final bool enCola = await _repository.reportar(
      trasladoId: _trasladoId!,
      motivo: motivo,
      nota: nota,
      ubicacion: ubicacion,
    );
    if (!enCola) await _recargar();
    return enCola;
  }

  /// Cambia el mensaje y/o la nota de la incidencia pendiente
  Future<void> editar({required MotivoIncidenciaTrasladoEntity motivo, String? nota}) async {
    final IncidenciaTrasladoEntity? p = _pendiente;
    if (p == null) return;
    await _repository.actualizar(incidenciaId: p.id, motivo: motivo, nota: nota);
    await _recargar();
  }

  /// "Paciente localizado"
  Future<void> cerrar() async {
    final IncidenciaTrasladoEntity? p = _pendiente;
    if (p == null) return;
    await _repository.cerrarPorConductor(p.id);
    await _recargar();
  }

  Future<void> _cargarResueltas() async {
    try {
      final List<IncidenciaTrasladoEntity> todas = await _repository.getByTraslado(_trasladoId!);
      _resueltas = todas.where((IncidenciaTrasladoEntity i) => !i.pendiente).toList();
      _emitir();
    } catch (e) {
      debugPrint('⚠️ [IncidenciaServicioCubit] Historial: $e');
    }
  }

  Future<void> _recargar() async {
    try {
      _aplicar(await _repository.getPendientes());
    } catch (e) {
      debugPrint('⚠️ [IncidenciaServicioCubit] Recarga: $e');
    }
  }

  void _aplicar(List<IncidenciaTrasladoEntity> lista) {
    IncidenciaTrasladoEntity? encontrada;
    for (final IncidenciaTrasladoEntity i in lista) {
      if (i.trasladoId == _trasladoId) encontrada = i;
    }
    final IncidenciaTrasladoEntity? anterior = _pendiente;
    _pendiente = encontrada;
    _emitir();
    // La pendiente se ha cerrado: pasa al historial
    if (anterior != null && anterior.id != encontrada?.id) unawaited(_cargarResueltas());
  }

  void _emitir() {
    final String? id = _trasladoId;
    if (isClosed || id == null) return;
    emit(IncidenciaServicioState(pendiente: _pendiente, enCola: _repository.enColaPara(id), resueltas: _resueltas));
  }

  @override
  Future<void> close() async {
    _cola.removeListener(_emitir);
    await _sub?.cancel();
    return super.close();
  }
}
