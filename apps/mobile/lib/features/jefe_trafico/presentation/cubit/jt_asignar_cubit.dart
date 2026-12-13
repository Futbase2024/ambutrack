import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';
import '../../domain/repositories/jt_recursos_repository.dart';

/// Persona que puede conducir el traslado
class JtCandidato extends Equatable {
  const JtCandidato({required this.id, required this.nombre, this.detalle});

  final String id;
  final String nombre;
  final String? detalle;

  @override
  List<Object?> get props => <Object?>[id, nombre, detalle];
}

class JtAsignarState extends Equatable {
  const JtAsignarState({
    this.carga = CargaJefatura.cargando,
    this.candidatos = const <JtCandidato>[],
    this.vehiculos = const <VehiculoEntity>[],
    this.todoElPersonal = false,
    this.conductorId,
    this.vehiculoId,
    this.error,
  });

  final CargaJefatura carga;
  final List<JtCandidato> candidatos;

  /// Vehículos operativos
  final List<VehiculoEntity> vehiculos;

  /// false: solo técnicos en turno; true: todo el personal activo
  final bool todoElPersonal;
  final String? conductorId;
  final String? vehiculoId;
  final String? error;

  VehiculoEntity? get vehiculo {
    for (final VehiculoEntity v in vehiculos) {
      if (v.id == vehiculoId) {
        return v;
      }
    }
    return null;
  }

  bool get completo => conductorId != null && vehiculo != null;

  @override
  List<Object?> get props => <Object?>[carga, candidatos, vehiculos, todoElPersonal, conductorId, vehiculoId, error];
}

/// Elección de conductor y vehículo para asignar un traslado
class JtAsignarCubit extends Cubit<JtAsignarState> {
  JtAsignarCubit(this._recursos) : super(const JtAsignarState());

  final JtRecursosRepository _recursos;

  Future<void> cargar({String? conductorActual, String? vehiculoActual, bool todoElPersonal = false}) async {
    emit(
      _copia(
        carga: CargaJefatura.cargando,
        todos: todoElPersonal,
        conductor: conductorActual,
        vehiculo: vehiculoActual,
      ),
    );
    try {
      final List<Object> r = await Future.wait<Object>(<Future<Object>>[
        if (todoElPersonal) _recursos.getPersonalActivo() else _recursos.getTecnicosEnTurno(DateTime.now()),
        _recursos.getVehiculos(),
      ]);
      if (isClosed) {
        return;
      }
      final List<JtCandidato> candidatos = todoElPersonal
          ? _dePersonal(r[0] as List<TPersonalEntity>)
          : _deTecnicos(r[0] as List<TecnicoEnTurnoEntity>);
      final List<VehiculoEntity> vehiculos = ordenarFlota(
        (r[1] as List<VehiculoEntity>).where((VehiculoEntity v) => v.estado == VehiculoEstado.activo).toList(),
      );
      emit(_copia(carga: CargaJefatura.listo, candidatos: candidatos, vehiculos: vehiculos));
    } catch (e) {
      debugPrint('❌ [JtAsignarCubit] Error al cargar: $e');
      if (!isClosed) {
        emit(_copia(carga: CargaJefatura.error, error: 'No se han podido cargar el personal y la flota.'));
      }
    }
  }

  Future<void> verTodoElPersonal({required bool todos}) =>
      cargar(conductorActual: state.conductorId, vehiculoActual: state.vehiculoId, todoElPersonal: todos);

  void elegirConductor(String? id) => emit(_copia(conductor: id));

  void elegirVehiculo(String? id) => emit(_copia(vehiculo: id));

  static List<JtCandidato> _deTecnicos(List<TecnicoEnTurnoEntity> tecnicos) {
    final DateFormat hora = DateFormat('HH:mm');
    return tecnicos
        .map(
          (TecnicoEnTurnoEntity t) => JtCandidato(
            id: t.personalId,
            nombre: t.nombre.toUpperCase(),
            detalle: '${t.categoria} · ${hora.format(t.inicioTurno.toLocal())}-${hora.format(t.finTurno.toLocal())}',
          ),
        )
        .toList()
      ..sort((JtCandidato a, JtCandidato b) => a.nombre.compareTo(b.nombre));
  }

  static List<JtCandidato> _dePersonal(List<TPersonalEntity> personal) {
    return personal.map((TPersonalEntity p) => JtCandidato(id: p.id, nombre: p.nombreCompleto.toUpperCase())).toList()
      ..sort((JtCandidato a, JtCandidato b) => a.nombre.compareTo(b.nombre));
  }

  JtAsignarState _copia({
    CargaJefatura? carga,
    List<JtCandidato>? candidatos,
    List<VehiculoEntity>? vehiculos,
    bool? todos,
    String? conductor,
    String? vehiculo,
    String? error,
  }) {
    return JtAsignarState(
      carga: carga ?? state.carga,
      candidatos: candidatos ?? state.candidatos,
      vehiculos: vehiculos ?? state.vehiculos,
      todoElPersonal: todos ?? state.todoElPersonal,
      conductorId: conductor ?? state.conductorId,
      vehiculoId: vehiculo ?? state.vehiculoId,
      error: error,
    );
  }
}
