import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/checklist_repository.dart';
import '../../domain/services/checklist_resumen.dart';

/// Datos de apoyo de la lista y del formulario: matrícula y kilometraje del
/// vehículo y nº de elementos del checklist diario. Cada uno queda null si su
/// consulta falla.
class ChecklistContexto extends Equatable {
  const ChecklistContexto({this.matricula, this.kmActual, this.elementosDiario});

  final String? matricula;
  final double? kmActual;
  final int? elementosDiario;

  @override
  List<Object?> get props => <Object?>[matricula, kmActual, elementosDiario];
}

/// Carga la matrícula y la plantilla del Pre-Servicio en paralelo.
class ChecklistContextoCubit extends Cubit<ChecklistContexto> {
  ChecklistContextoCubit(this._repository) : super(const ChecklistContexto());

  final ChecklistRepository _repository;

  Future<void> cargar(String vehiculoId) async {
    final (VehiculoEntity? vehiculo, List<ItemChecklistEntity>? plantilla) = await (
      _seguro(() => _repository.getVehiculo(vehiculoId)),
      _seguro(() => _repository.getPlantillaItems(ChecklistResumen.tipoDiario)),
    ).wait;
    if (isClosed) return;
    emit(
      ChecklistContexto(
        matricula: vehiculo?.matricula,
        kmActual: vehiculo?.kmActual,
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
