import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../registro_horario/domain/repositories/turno_actual_repository.dart';
import '../../domain/repositories/checklist_repository.dart';
import '../../domain/services/checklist_resumen.dart';

/// Datos de apoyo de la lista y del formulario: matrícula y kilometraje del
/// vehículo, km del inicio de turno y nº de elementos del checklist diario.
/// Cada uno queda null si su consulta falla.
class ChecklistContexto extends Equatable {
  const ChecklistContexto({this.matricula, this.kmActual, this.kmInicioTurno, this.elementosDiario});

  final String? matricula;
  final double? kmActual;

  /// Km anotados al iniciar el turno abierto, si fue con este mismo vehículo
  final int? kmInicioTurno;
  final int? elementosDiario;

  /// Km para rellenar el pre-servicio: los del inicio de turno o, si no hay,
  /// los últimos del vehículo
  int? get kmPreServicio {
    final double? km = kmActual;
    return kmInicioTurno ?? (km != null && km > 0 ? km.round() : null);
  }

  @override
  List<Object?> get props => <Object?>[matricula, kmActual, kmInicioTurno, elementosDiario];
}

/// Carga la matrícula, la plantilla del Pre-Servicio y (con [personalId]) el
/// inicio de turno abierto, en paralelo.
class ChecklistContextoCubit extends Cubit<ChecklistContexto> {
  ChecklistContextoCubit(this._repository, {TurnoActualRepository? turnoActual})
      : _turnoActual = turnoActual,
        super(const ChecklistContexto());

  final ChecklistRepository _repository;
  final TurnoActualRepository? _turnoActual;

  Future<void> cargar(String vehiculoId, {String? personalId}) async {
    final TurnoActualRepository? turnoActual = _turnoActual;
    final (VehiculoEntity? vehiculo, List<ItemChecklistEntity>? plantilla, InicioTurnoEntity? inicio) = await (
      _seguro(() => _repository.getVehiculo(vehiculoId)),
      _seguro(() => _repository.getPlantillaItems(ChecklistResumen.tipoDiario)),
      _seguro(
        () => turnoActual == null || personalId == null
            ? Future<InicioTurnoEntity?>.value()
            : turnoActual.obtenerInicioAbierto(personalId),
      ),
    ).wait;
    if (isClosed) return;
    emit(
      ChecklistContexto(
        matricula: vehiculo?.matricula,
        kmActual: vehiculo?.kmActual,
        kmInicioTurno: inicio?.vehiculoId == vehiculoId ? inicio?.kmInicial : null,
        elementosDiario: plantilla?.length,
      ),
    );
  }

  /// Solo la matrícula (pantalla de detalle).
  Future<void> cargarMatricula(String vehiculoId) async {
    final VehiculoEntity? vehiculo = await _seguro(() => _repository.getVehiculo(vehiculoId));
    if (isClosed) return;
    emit(ChecklistContexto(matricula: vehiculo?.matricula));
  }

  Future<T?> _seguro<T>(Future<T?> Function() consulta) async {
    try {
      return await consulta();
    } catch (e) {
      debugPrint('⚠️ [ChecklistContextoCubit] $e');
      return null;
    }
  }
}
