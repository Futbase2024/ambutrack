import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../registro_horario/domain/repositories/turno_actual_repository.dart';
import '../../../servicios/domain/repositories/traslados_repository.dart';
import '../../domain/parte_turno.dart';

/// Estado de la lista de partes diarios
sealed class PartesListaState extends Equatable {
  const PartesListaState();

  @override
  List<Object?> get props => <Object?>[];
}

final class PartesListaLoading extends PartesListaState {
  const PartesListaLoading();
}

final class PartesListaLoaded extends PartesListaState {
  const PartesListaLoaded({required this.hoy, required this.anteriores});

  /// Parte de hoy (null si aún no se ha iniciado turno)
  final ParteTurno? hoy;

  /// Partes de días anteriores, del más reciente al más antiguo
  final List<ParteTurno> anteriores;

  @override
  List<Object?> get props => <Object?>[hoy, anteriores];
}

final class PartesListaError extends PartesListaState {
  const PartesListaError(this.message);

  final String message;

  @override
  List<Object?> get props => <Object?>[message];
}

/// Carga los partes (inicios de turno) del trabajador de los últimos días
class PartesListaCubit extends Cubit<PartesListaState> {
  PartesListaCubit({
    required TurnoActualRepository turnoRepository,
    required TrasladosRepository trasladosRepository,
    required String personalId,
    DateTime Function()? reloj,
  })  : _turnos = turnoRepository,
        _traslados = trasladosRepository,
        _personalId = personalId,
        _reloj = reloj ?? DateTime.now,
        super(const PartesListaLoading());

  final TurnoActualRepository _turnos;
  final TrasladosRepository _traslados;
  final String _personalId;
  final DateTime Function() _reloj;

  /// Días hacia atrás que se muestran en "Partes anteriores"
  static const int diasHistorial = 30;

  Future<void> cargar() async {
    if (state is! PartesListaLoaded) {
      emit(const PartesListaLoading());
    }
    try {
      final DateTime hoy = ParteTurno.soloFecha(_reloj());
      final DateTime desde = hoy.subtract(const Duration(days: diasHistorial));
      final DateTime manana = hoy.add(const Duration(days: 1));
      final List<Object> res = await Future.wait<Object>(<Future<Object>>[
        _turnos.obtenerIniciosTurno(_personalId, desde: desde, hasta: manana),
        _traslados.getByRangoFechas(fechaInicio: desde, fechaFin: hoy, idConductor: _personalId),
      ]);
      final List<ParteTurno> partes = ParteTurno.construir(
        inicios: res[0] as List<InicioTurnoEntity>,
        traslados: res[1] as List<TrasladoEntity>,
      );
      // De hoy: el turno abierto si lo hay; si no, el más reciente
      final List<ParteTurno> deHoy = partes.where((ParteTurno p) => p.fecha == hoy).toList();
      final ParteTurno? parteHoy =
          deHoy.where((ParteTurno p) => !p.enviado).firstOrNull ?? deHoy.firstOrNull;
      emit(PartesListaLoaded(
        hoy: parteHoy,
        anteriores: partes.where((ParteTurno p) => !identical(p, parteHoy)).toList(),
      ));
    } catch (e) {
      debugPrint('❌ [PartesLista] Error al cargar los partes: $e');
      emit(const PartesListaError('No se pudieron cargar los partes diarios'));
    }
  }
}
