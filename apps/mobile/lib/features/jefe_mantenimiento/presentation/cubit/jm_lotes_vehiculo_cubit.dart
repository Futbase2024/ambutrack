import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/error_mapper.dart';
import '../../domain/repositories/jm_reposicion_repository.dart';

class JmLotesVehiculoState extends Equatable {
  const JmLotesVehiculoState({
    this.cargando = true,
    this.lotes = const <LoteVehiculoEntity>[],
    this.almacen = const <LoteAlmacenEntity>[],
    this.procesando = false,
    this.error,
  });

  final bool cargando;

  /// Lotes de la línea del vehículo
  final List<LoteVehiculoEntity> lotes;

  /// Lotes del almacén del mismo producto (FEFO primero) para reponer
  final List<LoteAlmacenEntity> almacen;
  final bool procesando;
  final String? error;

  JmLotesVehiculoState copyWith({
    bool? cargando,
    List<LoteVehiculoEntity>? lotes,
    List<LoteAlmacenEntity>? almacen,
    bool? procesando,
    String? error,
  }) => JmLotesVehiculoState(
    cargando: cargando ?? this.cargando,
    lotes: lotes ?? this.lotes,
    almacen: almacen ?? this.almacen,
    procesando: procesando ?? this.procesando,
    error: error,
  );

  @override
  List<Object?> get props => <Object?>[cargando, lotes, almacen, procesando, error];
}

/// Lotes de una línea de dotación: reponer el caducado, devolver al almacén o dar de baja
class JmLotesVehiculoCubit extends Cubit<JmLotesVehiculoState> {
  JmLotesVehiculoCubit(this._repository, {required this.linea}) : super(const JmLotesVehiculoState());

  final JmReposicionRepository _repository;
  final StockVehiculoEntity linea;

  Future<void> cargar() async {
    try {
      final List<Object> r = await Future.wait<Object>(<Future<Object>>[
        _repository.getLotesLinea(linea.id),
        _repository.getLotesAlmacen(linea.productoId),
      ]);
      emit(
        state.copyWith(
          cargando: false,
          lotes: r[0] as List<LoteVehiculoEntity>,
          almacen: (r[1] as List<LoteAlmacenEntity>).where((LoteAlmacenEntity l) => !l.caducado).toList(),
        ),
      );
    } catch (e) {
      debugPrint('❌ [JmLotesVehiculoCubit] $e');
      emit(state.copyWith(cargando: false, error: ErrorMapper.mensaje(e, accion: 'cargar los lotes')));
    }
  }

  Future<String?> reponer({
    required LoteVehiculoEntity lote,
    required LoteAlmacenEntity origen,
    String? motivoNoFefo,
  }) => _ejecutar(
        () => _repository.reponer(loteId: lote.id, stockId: origen.stockId, motivoNoFefo: motivoNoFefo),
        'reponer el lote',
      );

  Future<String?> devolver({required LoteVehiculoEntity lote, required int cantidad}) => _ejecutar(
    () => _repository.devolver(loteId: lote.id, cantidad: cantidad, motivo: 'Devolución desde la ficha del vehículo'),
    'devolver al almacén',
  );

  Future<String?> baja({required LoteVehiculoEntity lote, required String motivo}) =>
      _ejecutar(() => _repository.baja(loteId: lote.id, motivo: motivo), 'dar de baja el lote');

  Future<String?> _ejecutar(Future<void> Function() accion, String descripcion) async {
    emit(state.copyWith(procesando: true));
    try {
      await accion();
      emit(state.copyWith(procesando: false));
      await cargar();
      return null;
    } catch (e) {
      debugPrint('❌ [JmLotesVehiculoCubit] $descripcion: $e');
      emit(state.copyWith(procesando: false));
      return ErrorMapper.mensaje(e, accion: descripcion);
    }
  }
}
