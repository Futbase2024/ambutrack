import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/almacen/domain/repositories/reposicion_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Estado de la bandeja de solicitudes de reposición
class SolicitudesReposicionState extends Equatable {
  const SolicitudesReposicionState({
    this.cargando = true,
    this.procesando = false,
    this.solicitudes = const <SolicitudReposicionEntity>[],
    this.filtro = EstadoSolicitudReposicion.pendiente,
    this.error,
  });

  final bool cargando;
  final bool procesando;
  final List<SolicitudReposicionEntity> solicitudes;

  /// null = todas
  final EstadoSolicitudReposicion? filtro;
  final String? error;

  SolicitudesReposicionState copyWith({
    bool? cargando,
    bool? procesando,
    List<SolicitudReposicionEntity>? solicitudes,
    EstadoSolicitudReposicion? Function()? filtro,
    String? error,
  }) {
    return SolicitudesReposicionState(
      cargando: cargando ?? this.cargando,
      procesando: procesando ?? this.procesando,
      solicitudes: solicitudes ?? this.solicitudes,
      filtro: filtro != null ? filtro() : this.filtro,
      error: error,
    );
  }

  @override
  List<Object?> get props => <Object?>[cargando, procesando, solicitudes, filtro, error];
}

/// Bandeja de solicitudes: carga por estado, servir (FEFO), atender sin almacén y rechazar
class SolicitudesReposicionCubit extends Cubit<SolicitudesReposicionState> {
  SolicitudesReposicionCubit(this._repository) : super(const SolicitudesReposicionState());

  final ReposicionRepository _repository;

  Future<void> cargar() async {
    emit(state.copyWith(cargando: true));
    try {
      final List<SolicitudReposicionEntity> lista = await _repository.getSolicitudes(estado: state.filtro);
      emit(state.copyWith(cargando: false, solicitudes: lista));
    } catch (e) {
      debugPrint('❌ SolicitudesReposicionCubit.cargar: $e');
      emit(state.copyWith(cargando: false, error: _mensaje(e, 'cargar las solicitudes')));
    }
  }

  Future<void> cambiarFiltro(EstadoSolicitudReposicion? filtro) async {
    emit(state.copyWith(filtro: () => filtro));
    await cargar();
  }

  Future<List<LoteAlmacenEntity>> lotesAlmacen(String productoId) async {
    final List<LoteAlmacenEntity> lotes = await _repository.getLotesAlmacen(productoId);
    return lotes.where((LoteAlmacenEntity l) => !l.caducado).toList();
  }

  /// Devuelve el mensaje de error o null si fue bien
  Future<String?> servir({
    required SolicitudReposicionEntity solicitud,
    required LoteAlmacenEntity lote,
    required int cantidad,
    String? motivoNoFefo,
    bool retirarCaducado = true,
  }) {
    return _ejecutar(
      () => _repository.servir(
        solicitudId: solicitud.id,
        stockId: lote.stockId,
        cantidad: cantidad,
        motivoNoFefo: motivoNoFefo,
        retirarCaducado: retirarCaducado,
      ),
      'servir la solicitud',
    );
  }

  Future<String?> rechazar(SolicitudReposicionEntity solicitud, String motivo) {
    return _ejecutar(
      () => _repository.rechazar(solicitudId: solicitud.id, motivo: motivo),
      'rechazar la solicitud',
    );
  }

  Future<String?> atenderSinAlmacen(SolicitudReposicionEntity solicitud, String nota) {
    return _ejecutar(
      () => _repository.atenderSinAlmacen(solicitudId: solicitud.id, nota: nota),
      'atender la solicitud',
    );
  }

  Future<String?> _ejecutar(Future<void> Function() accion, String descripcion) async {
    emit(state.copyWith(procesando: true));
    try {
      await accion();
      emit(state.copyWith(procesando: false));
      await cargar();
      return null;
    } catch (e) {
      debugPrint('❌ SolicitudesReposicionCubit $descripcion: $e');
      emit(state.copyWith(procesando: false));
      return _mensaje(e, descripcion);
    }
  }

  String _mensaje(Object e, String accion) =>
      e is ReposicionException ? e.mensaje : 'No se ha podido $accion. Inténtalo de nuevo.';
}
