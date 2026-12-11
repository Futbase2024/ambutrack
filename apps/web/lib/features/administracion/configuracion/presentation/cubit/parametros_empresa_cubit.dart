import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/administracion/multicentro/domain/repositories/empresas_tenant_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Estado de los parámetros de funcionamiento de la empresa
class ParametrosEmpresaState extends Equatable {
  const ParametrosEmpresaState({this.parametros, this.cargando = true, this.guardando = false, this.error});

  final ParametrosEmpresaEntity? parametros;
  final bool cargando;
  final bool guardando;

  /// Error al cargar (los errores al guardar se devuelven en [ParametrosEmpresaCubit.guardar])
  final String? error;

  ParametrosEmpresaState copyWith({
    ParametrosEmpresaEntity? parametros,
    bool? cargando,
    bool? guardando,
    String? error,
  }) {
    return ParametrosEmpresaState(
      parametros: parametros ?? this.parametros,
      cargando: cargando ?? this.cargando,
      guardando: guardando ?? this.guardando,
      error: error,
    );
  }

  @override
  List<Object?> get props => <Object?>[parametros, cargando, guardando, error];
}

/// Carga y guarda los parámetros de la empresa (`empresas.configuracion.parametros`)
class ParametrosEmpresaCubit extends Cubit<ParametrosEmpresaState> {
  ParametrosEmpresaCubit(this._repository) : super(const ParametrosEmpresaState());

  final EmpresasTenantRepository _repository;

  Future<void> cargar() async {
    emit(state.copyWith(cargando: true));
    try {
      final ParametrosEmpresaEntity p = await _repository.getParametros();
      emit(state.copyWith(parametros: p, cargando: false));
    } catch (e) {
      debugPrint('❌ ParametrosEmpresaCubit: $e');
      emit(state.copyWith(cargando: false, error: e.toString().replaceFirst('Exception: ', '')));
    }
  }

  /// Guarda y devuelve el mensaje de error, o null si ha ido bien
  Future<String?> guardar(ParametrosEmpresaEntity parametros) async {
    final String? invalido = parametros.error;
    if (invalido != null) {
      return invalido;
    }
    emit(state.copyWith(guardando: true));
    try {
      final ParametrosEmpresaEntity p = await _repository.guardarParametros(parametros);
      emit(state.copyWith(parametros: p, guardando: false));
      return null;
    } catch (e) {
      debugPrint('❌ ParametrosEmpresaCubit: $e');
      emit(state.copyWith(guardando: false));
      return e.toString().replaceFirst('Exception: ', '');
    }
  }
}
