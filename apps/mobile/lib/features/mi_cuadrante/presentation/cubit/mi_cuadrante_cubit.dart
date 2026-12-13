import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/mi_cuadrante_repository.dart';
import 'mi_cuadrante_state.dart';

/// Carga los turnos del trabajador: desde hace [diasAtras] hasta [diasAdelante]
class MiCuadranteCubit extends Cubit<MiCuadranteState> {
  MiCuadranteCubit(this._repository, {required this.idPersonal, DateTime Function()? ahora})
      : _ahora = ahora ?? DateTime.now,
        super(const MiCuadranteState());

  static const int diasAtras = 7;
  static const int diasAdelante = 35;

  final MiCuadranteRepository _repository;
  final String idPersonal;
  final DateTime Function() _ahora;

  Future<void> cargar() async {
    emit(state.copyWith(status: MiCuadranteStatus.cargando));
    final DateTime hoy = _ahora();
    final DateTime inicioHoy = DateTime(hoy.year, hoy.month, hoy.day);
    final DateTime desde = inicioHoy.subtract(const Duration(days: diasAtras));
    final DateTime hasta = inicioHoy.add(const Duration(days: diasAdelante + 1));
    try {
      final List<TurnoEntity> turnos = await _repository.getMisTurnos(idPersonal, desde: desde);
      final List<TurnoEntity> enRango = turnos.where((TurnoEntity t) => t.fechaInicio.isBefore(hasta)).toList()
        ..sort((TurnoEntity a, TurnoEntity b) => a.inicioReal.compareTo(b.inicioReal));
      emit(state.copyWith(status: MiCuadranteStatus.listo, turnos: enRango));
    } catch (e) {
      debugPrint('❌ [MiCuadranteCubit] Error al cargar turnos: $e');
      emit(state.copyWith(status: MiCuadranteStatus.error, error: 'No se pudieron cargar tus turnos.'));
    }
  }
}
