import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/auth/enums/app_module.dart';
import 'package:ambutrack_web/core/auth/enums/user_role.dart';
import 'package:ambutrack_web/core/auth/permissions/crud_permissions.dart';
import 'package:ambutrack_web/core/auth/services/role_service.dart';
import 'package:ambutrack_web/features/turnos/domain/repositories/preferencias_turno_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Resultado de la última operación de escritura
enum PreferenciaTurnoOperacion { ninguna, guardando, guardada, borrada, error }

/// Estado de la pestaña de preferencias de turno de un empleado
class PreferenciaTurnoState extends Equatable {
  const PreferenciaTurnoState({
    this.cargando = true,
    this.preferencia,
    this.puedeEditar = false,
    this.operacion = PreferenciaTurnoOperacion.ninguna,
    this.error,
  });

  final bool cargando;

  /// null = el empleado no tiene preferencias guardadas
  final PreferenciaTurnoEntity? preferencia;

  /// Solo admin y jefe de personal (lo mismo que exige la RLS)
  final bool puedeEditar;
  final PreferenciaTurnoOperacion operacion;
  final String? error;

  PreferenciaTurnoState copyWith({
    bool? cargando,
    PreferenciaTurnoEntity? preferencia,
    bool sinPreferencia = false,
    bool? puedeEditar,
    PreferenciaTurnoOperacion? operacion,
    String? error,
  }) {
    return PreferenciaTurnoState(
      cargando: cargando ?? this.cargando,
      preferencia: sinPreferencia ? null : (preferencia ?? this.preferencia),
      puedeEditar: puedeEditar ?? this.puedeEditar,
      operacion: operacion ?? this.operacion,
      error: error,
    );
  }

  @override
  List<Object?> get props => <Object?>[cargando, preferencia, puedeEditar, operacion, error];
}

/// Carga, guarda y borra las preferencias de turno de un empleado
class PreferenciaTurnoCubit extends Cubit<PreferenciaTurnoState> {
  PreferenciaTurnoCubit(this._repository, this._roleService, this.personalId) : super(const PreferenciaTurnoState());

  final PreferenciasTurnoRepository _repository;
  final RoleService _roleService;
  final String personalId;

  Future<void> cargar() async {
    try {
      final UserRole rol = await _roleService.getCurrentUserRole();
      final PreferenciaTurnoEntity? pref = await _repository.getByPersonal(personalId);
      emit(PreferenciaTurnoState(
        cargando: false,
        preferencia: pref,
        puedeEditar: CrudPermissions.canUpdate(rol, AppModule.personal),
      ));
    } catch (e) {
      debugPrint('❌ PreferenciaTurnoCubit: error al cargar: $e');
      emit(state.copyWith(cargando: false, error: 'No se pudieron cargar las preferencias: $e'));
    }
  }

  Future<void> guardar(PreferenciaTurnoEntity preferencia) async {
    emit(state.copyWith(operacion: PreferenciaTurnoOperacion.guardando));
    try {
      final PreferenciaTurnoEntity guardada = await _repository.save(preferencia);
      emit(state.copyWith(preferencia: guardada, operacion: PreferenciaTurnoOperacion.guardada));
    } catch (e) {
      debugPrint('❌ PreferenciaTurnoCubit: error al guardar: $e');
      emit(state.copyWith(operacion: PreferenciaTurnoOperacion.error, error: '$e'));
    }
  }

  Future<void> borrar() async {
    emit(state.copyWith(operacion: PreferenciaTurnoOperacion.guardando));
    try {
      await _repository.deleteByPersonal(personalId);
      emit(state.copyWith(sinPreferencia: true, operacion: PreferenciaTurnoOperacion.borrada));
    } catch (e) {
      debugPrint('❌ PreferenciaTurnoCubit: error al borrar: $e');
      emit(state.copyWith(operacion: PreferenciaTurnoOperacion.error, error: '$e'));
    }
  }
}
