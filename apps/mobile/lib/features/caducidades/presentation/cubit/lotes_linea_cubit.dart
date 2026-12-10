import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/error_mapper.dart';
import '../../domain/repositories/caducidades_repository.dart';

/// Estado de los lotes de una línea de dotación
class LotesLineaState extends Equatable {
  const LotesLineaState({this.cargando = true, this.lotes = const <LoteVehiculoEntity>[], this.error});

  final bool cargando;
  final List<LoteVehiculoEntity> lotes;
  final String? error;

  @override
  List<Object?> get props => <Object?>[cargando, lotes, error];
}

/// Lotes (lote, caducidad, unidades) de una línea de `stock_vehiculo` y su edición
class LotesLineaCubit extends Cubit<LotesLineaState> {
  LotesLineaCubit({required CaducidadesRepository repository, required this.stockVehiculoId})
    : _repository = repository,
      super(const LotesLineaState());

  final CaducidadesRepository _repository;
  final String stockVehiculoId;

  Future<void> cargar() async {
    try {
      final List<LoteVehiculoEntity> lotes = await _repository.getLotesLinea(stockVehiculoId);
      emit(LotesLineaState(cargando: false, lotes: lotes));
    } catch (e) {
      debugPrint('❌ LotesLineaCubit: $e');
      emit(
        LotesLineaState(cargando: false, lotes: state.lotes, error: ErrorMapper.mensaje(e, accion: 'cargar los lotes')),
      );
    }
  }

  /// Guarda los cambios de un lote. Devuelve el mensaje de error o null si fue bien
  Future<String?> editar({
    required String loteId,
    String? lote,
    DateTime? fechaCaducidad,
    required int cantidad,
  }) async {
    try {
      await _repository.editarLote(loteId: loteId, lote: lote, fechaCaducidad: fechaCaducidad, cantidad: cantidad);
      await cargar();
      return null;
    } catch (e) {
      debugPrint('❌ LotesLineaCubit.editar: $e');
      return ErrorMapper.mensaje(e, accion: 'guardar el lote');
    }
  }
}
