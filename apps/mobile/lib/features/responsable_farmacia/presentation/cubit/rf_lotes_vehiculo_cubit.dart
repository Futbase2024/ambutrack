import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/error_mapper.dart';
import '../../domain/repositories/rf_flota_repository.dart';
import '../../domain/repositories/rf_reposicion_repository.dart';

class RfLotesVehiculoState extends Equatable {
  const RfLotesVehiculoState({
    this.cargando = true,
    this.lotes = const <LoteVehiculoEntity>[],
    this.almacen = const <LoteAlmacenEntity>[],
    this.destinos = const <VehiculoEntity>[],
    this.procesando = false,
    this.error,
  });

  final bool cargando;

  /// Lotes de la línea del vehículo
  final List<LoteVehiculoEntity> lotes;

  /// Lotes del almacén del mismo producto (FEFO primero) para reponer
  final List<LoteAlmacenEntity> almacen;

  /// Vehículos a los que se puede traspasar material (todos menos el de origen y los de baja)
  final List<VehiculoEntity> destinos;
  final bool procesando;
  final String? error;

  RfLotesVehiculoState copyWith({
    bool? cargando,
    List<LoteVehiculoEntity>? lotes,
    List<LoteAlmacenEntity>? almacen,
    List<VehiculoEntity>? destinos,
    bool? procesando,
    String? error,
  }) => RfLotesVehiculoState(
    cargando: cargando ?? this.cargando,
    lotes: lotes ?? this.lotes,
    almacen: almacen ?? this.almacen,
    destinos: destinos ?? this.destinos,
    procesando: procesando ?? this.procesando,
    error: error,
  );

  @override
  List<Object?> get props => <Object?>[cargando, lotes, almacen, destinos, procesando, error];
}

/// Lotes de una línea de dotación: reponer el caducado, devolver al almacén, pasar a otro vehículo o dar de baja
class RfLotesVehiculoCubit extends Cubit<RfLotesVehiculoState> {
  RfLotesVehiculoCubit(this._repository, this._flota, {required this.linea}) : super(const RfLotesVehiculoState());

  final RfReposicionRepository _repository;
  final RfFlotaRepository _flota;
  final StockVehiculoEntity linea;

  Future<void> cargar() async {
    try {
      final List<Object> r = await Future.wait<Object>(<Future<Object>>[
        _repository.getLotesLinea(linea.id),
        _repository.getLotesAlmacen(linea.productoId),
        _flota.getVehiculos(),
      ]);
      final List<VehiculoEntity> destinos = (r[2] as List<VehiculoEntity>)
          .where((VehiculoEntity v) => v.id != linea.vehiculoId && v.estado != VehiculoEstado.baja)
          .toList();
      emit(
        state.copyWith(
          cargando: false,
          lotes: r[0] as List<LoteVehiculoEntity>,
          almacen: (r[1] as List<LoteAlmacenEntity>).where((LoteAlmacenEntity l) => !l.caducado).toList(),
          destinos: destinos,
        ),
      );
    } catch (e) {
      debugPrint('❌ [RfLotesVehiculoCubit] $e');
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

  Future<String?> devolver({required LoteVehiculoEntity lote, required int cantidad, String? motivo}) => _ejecutar(
    () => _repository.devolver(
      loteId: lote.id,
      cantidad: cantidad,
      motivo: motivo ?? 'Devolución desde la ficha del vehículo',
    ),
    'devolver al almacén',
  );

  Future<String?> traspasar({
    required LoteVehiculoEntity lote,
    required VehiculoEntity destino,
    required int cantidad,
    String? motivo,
  }) => _ejecutar(
    () => _repository.traspasar(loteId: lote.id, vehiculoDestinoId: destino.id, cantidad: cantidad, motivo: motivo),
    'pasar el material al otro vehículo',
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
      debugPrint('❌ [RfLotesVehiculoCubit] $descripcion: $e');
      emit(state.copyWith(procesando: false));
      return ErrorMapper.mensaje(e, accion: descripcion);
    }
  }
}
