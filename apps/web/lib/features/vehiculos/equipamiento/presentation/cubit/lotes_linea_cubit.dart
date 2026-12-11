import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/almacen/domain/repositories/reposicion_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Estado de los lotes de una línea de dotación
class LotesLineaState extends Equatable {
  const LotesLineaState({this.cargando = true, this.lotes = const <LoteVehiculoEntity>[], this.error});

  final bool cargando;
  final List<LoteVehiculoEntity> lotes;
  final String? error;

  int get total => lotes.fold<int>(0, (int a, LoteVehiculoEntity l) => a + l.cantidad);

  @override
  List<Object?> get props => <Object?>[cargando, lotes, error];
}

/// Carga los lotes (`stock_vehiculo_lotes`) de una línea de equipamiento.
///
/// Se registra a mano en `initializeDependencies()` (sin build_runner).
class LotesLineaCubit extends Cubit<LotesLineaState> {
  LotesLineaCubit(this._repository) : super(const LotesLineaState());

  final ReposicionRepository _repository;

  Future<void> cargar(String stockVehiculoId) async {
    emit(const LotesLineaState());
    try {
      final List<LoteVehiculoEntity> lotes = await _repository.getLotesLinea(stockVehiculoId);
      emit(LotesLineaState(cargando: false, lotes: lotes));
    } catch (e) {
      debugPrint('❌ LotesLineaCubit: $e');
      emit(LotesLineaState(cargando: false, error: e.toString().replaceFirst('Exception: ', '')));
    }
  }
}
