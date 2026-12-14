import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/mi_cuadrante_repository.dart';
import 'mi_cuadrante_agenda.dart';
import 'mi_cuadrante_state.dart';

/// Turnos del trabajador por semana, mes o año.
///
/// La consulta devuelve todo lo que empieza a partir de `desde`, así que se
/// guarda lo cargado y solo se vuelve a pedir al ir a un periodo anterior.
class MiCuadranteCubit extends Cubit<MiCuadranteState> {
  MiCuadranteCubit(this._repository, {required this.idPersonal, DateTime Function()? ahora})
      : _ahora = ahora ?? DateTime.now,
        super(MiCuadranteState(ancla: soloDia((ahora ?? DateTime.now)())));

  final MiCuadranteRepository _repository;
  final String idPersonal;
  final DateTime Function() _ahora;

  List<TurnoEntity> _todos = const <TurnoEntity>[];
  DateTime? _cargadoDesde;

  /// Recarga desde el servidor el periodo visible (pull-to-refresh / reintentar)
  Future<void> cargar() => _mostrar(state.vista, state.ancla, forzar: true);

  Future<void> cambiarVista(VistaCuadrante vista) => _mostrar(vista, state.ancla);

  Future<void> anterior() => _mostrar(state.vista, desplazar(state.vista, state.ancla, -1));

  Future<void> siguiente() => _mostrar(state.vista, desplazar(state.vista, state.ancla, 1));

  Future<void> irAHoy() => _mostrar(state.vista, soloDia(_ahora()));

  /// Desde la vista anual: abrir un mes concreto
  Future<void> verMes(DateTime mes) => _mostrar(VistaCuadrante.mes, DateTime(mes.year, mes.month));

  Future<void> _mostrar(VistaCuadrante vista, DateTime ancla, {bool forzar = false}) async {
    final RangoCuadrante rango = rangoDe(vista, ancla);
    final DateTime? cargado = _cargadoDesde;
    if (!forzar && cargado != null && !rango.desde.isBefore(cargado)) {
      _emitirPeriodo(vista, ancla, rango);
      return;
    }
    emit(state.copyWith(status: MiCuadranteStatus.cargando, vista: vista, ancla: ancla));
    try {
      final List<TurnoEntity> turnos = await _repository.getMisTurnos(idPersonal, desde: rango.desde);
      _todos = List<TurnoEntity>.of(turnos)
        ..sort((TurnoEntity a, TurnoEntity b) => a.inicioReal.compareTo(b.inicioReal));
      _cargadoDesde = rango.desde;
      _emitirPeriodo(vista, ancla, rango);
    } catch (e) {
      debugPrint('❌ [MiCuadranteCubit] Error al cargar turnos: $e');
      emit(state.copyWith(status: MiCuadranteStatus.error, error: 'No se pudieron cargar tus turnos.'));
    }
  }

  void _emitirPeriodo(VistaCuadrante vista, DateTime ancla, RangoCuadrante rango) {
    final List<TurnoEntity> enRango =
        _todos.where((TurnoEntity t) => rango.contiene(soloDia(t.fechaInicio.toLocal()))).toList();
    emit(MiCuadranteState(
      status: MiCuadranteStatus.listo,
      vista: vista,
      ancla: ancla,
      turnos: enRango,
      proximo: turnoActualOProximo(_todos, _ahora()),
    ));
  }
}
