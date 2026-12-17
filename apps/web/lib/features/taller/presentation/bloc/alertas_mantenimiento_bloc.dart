import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/taller/domain/repositories/alerta_mantenimiento_repository.dart';
import 'package:ambutrack_web/features/taller/presentation/bloc/alertas_mantenimiento_event.dart';
import 'package:ambutrack_web/features/taller/presentation/bloc/alertas_mantenimiento_state.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

/// Días de histórico de alertas resueltas que se cargan
const int kDiasHistoricoAlertas = 90;

/// BLoC de alertas de mantenimiento. El cálculo lo hace la BD
/// (`fn_refrescar_alertas_mantenimiento`); aquí se recalcula al cargar y se
/// gestionan las acciones del usuario (vista, posponer, reactivar, nota).
@injectable
class AlertasMantenimientoBloc extends Bloc<AlertasMantenimientoEvent, AlertasMantenimientoState> {
  AlertasMantenimientoBloc(this._repository) : super(const AlertasMantenimientoInitial()) {
    on<AlertasMantenimientoLoadRequested>(_onLoadRequested);
    on<AlertasMantenimientoAccionRequested>(_onAccionRequested);
    on<AlertasMantenimientoAccionMasivaRequested>(_onAccionMasivaRequested);
  }

  final AlertaMantenimientoRepository _repository;

  List<AlertaMantenimientoEntity> get _actuales {
    final AlertasMantenimientoState s = state;
    return s is AlertasMantenimientoLoaded ? s.alertas : <AlertaMantenimientoEntity>[];
  }

  Future<List<AlertaMantenimientoEntity>> _cargar() async {
    final DateTime desde = DateTime.now().subtract(const Duration(days: kDiasHistoricoAlertas));
    final List<AlertaMantenimientoEntity> alertas = await _repository.getAll(resueltasDesde: desde);
    return ordenarAlertas(alertas);
  }

  Future<void> _onLoadRequested(
    AlertasMantenimientoLoadRequested event,
    Emitter<AlertasMantenimientoState> emit,
  ) async {
    debugPrint('🔔 AlertasMantenimientoBloc: Recalculando y cargando alertas');
    emit(const AlertasMantenimientoLoading());
    bool refrescoFallido = false;
    try {
      await _repository.refrescar();
    } catch (e) {
      debugPrint('⚠️ AlertasMantenimientoBloc: No se pudo recalcular, se usa el último cálculo: $e');
      refrescoFallido = true;
    }
    try {
      final List<AlertaMantenimientoEntity> alertas = await _cargar();
      debugPrint('✅ AlertasMantenimientoBloc: ${alertas.length} alertas');
      emit(AlertasMantenimientoLoaded(alertas: alertas, refrescoFallido: refrescoFallido));
    } catch (e) {
      debugPrint('❌ AlertasMantenimientoBloc: Error al cargar: $e');
      emit(AlertasMantenimientoError(message: e.toString()));
    }
  }

  Future<void> _aplicar(AccionAlertaMantenimiento accion, String id, DateTime? hasta, String? nota) async {
    switch (accion) {
      case AccionAlertaMantenimiento.marcarVista:
        await _repository.marcarVista(id);
      case AccionAlertaMantenimiento.posponer:
        await _repository.posponer(id, hasta!, nota: nota);
      case AccionAlertaMantenimiento.reactivar:
        await _repository.reactivar(id);
      case AccionAlertaMantenimiento.nota:
        await _repository.guardarNota(id, nota);
    }
  }

  Future<void> _onAccionMasivaRequested(
    AlertasMantenimientoAccionMasivaRequested event,
    Emitter<AlertasMantenimientoState> emit,
  ) async {
    debugPrint('🔔 AlertasMantenimientoBloc: ${event.accion.name} sobre ${event.ids.length} alertas');
    int aplicadas = 0;
    final List<String> errores = <String>[];
    for (final String id in event.ids) {
      try {
        await _aplicar(event.accion, id, event.hasta, event.nota);
        aplicadas++;
      } catch (e) {
        debugPrint('❌ AlertasMantenimientoBloc: Error en ${event.accion.name} ($id): $e');
        errores.add(e.toString().replaceFirst('Exception: ', ''));
      }
    }
    List<AlertaMantenimientoEntity> alertas = _actuales;
    try {
      alertas = await _cargar();
    } catch (e) {
      debugPrint('❌ AlertasMantenimientoBloc: Error al recargar tras acción masiva: $e');
    }
    emit(
      AlertasMantenimientoAccionMasivaResult(
        alertas: alertas,
        accion: event.accion,
        aplicadas: aplicadas,
        errores: errores,
      ),
    );
  }

  Future<void> _onAccionRequested(
    AlertasMantenimientoAccionRequested event,
    Emitter<AlertasMantenimientoState> emit,
  ) async {
    debugPrint('🔔 AlertasMantenimientoBloc: ${event.accion.name} sobre ${event.id}');
    try {
      await _aplicar(event.accion, event.id, event.hasta, event.nota);
      emit(AlertasMantenimientoAccionSuccess(alertas: await _cargar(), accion: event.accion));
    } catch (e) {
      debugPrint('❌ AlertasMantenimientoBloc: Error en ${event.accion.name}: $e');
      emit(AlertasMantenimientoAccionFailure(alertas: _actuales, accion: event.accion, message: e.toString()));
    }
  }
}

/// Orden de la rejilla: pendientes primero, luego vistas, pospuestas y
/// resueltas; dentro de cada estado, por severidad y urgencia.
List<AlertaMantenimientoEntity> ordenarAlertas(List<AlertaMantenimientoEntity> alertas) {
  return List<AlertaMantenimientoEntity>.of(alertas)..sort((AlertaMantenimientoEntity a, AlertaMantenimientoEntity b) {
    final int porEstado = a.estado.index.compareTo(b.estado.index);
    if (porEstado != 0) {
      return porEstado;
    }
    final int porSeveridad = a.severidad.index.compareTo(b.severidad.index);
    return porSeveridad != 0 ? porSeveridad : a.urgencia.compareTo(b.urgencia);
  });
}
