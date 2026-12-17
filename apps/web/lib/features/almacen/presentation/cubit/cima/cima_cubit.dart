import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/almacen/domain/repositories/cima_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Estado de una consulta a CIMA
class CimaState extends Equatable {
  const CimaState({this.cargando = false, this.error, this.resultados});

  final bool cargando;
  final String? error;

  /// null hasta la primera consulta
  final List<PresentacionCimaEntity>? resultados;

  @override
  List<Object?> get props => <Object?>[cargando, error, resultados];
}

/// Consulta CIMA (AEMPS) por código nacional o por nombre.
///
/// Se registra a mano en `initializeDependencies()` (sin build_runner).
class CimaCubit extends Cubit<CimaState> {
  CimaCubit(this._repository) : super(const CimaState());

  final CimaRepository _repository;

  Future<void> buscarPorCn(String codigoNacional) =>
      _consultar(() => _repository.buscarPorCn(codigoNacional));

  Future<void> buscarPorNombre(String nombre) => _consultar(() => _repository.buscarPorNombre(nombre));

  void limpiar() => emit(const CimaState());

  Future<void> _consultar(Future<List<PresentacionCimaEntity>> Function() consulta) async {
    emit(const CimaState(cargando: true));
    try {
      emit(CimaState(resultados: await consulta()));
    } catch (e) {
      debugPrint('❌ CimaCubit: $e');
      emit(CimaState(error: e.toString().replaceFirst('Exception: ', '')));
    }
  }
}
