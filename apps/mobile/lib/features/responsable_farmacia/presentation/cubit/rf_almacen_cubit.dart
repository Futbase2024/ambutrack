import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/error_mapper.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../domain/repositories/rf_almacen_repository.dart';
import '../../domain/repositories/rf_flota_repository.dart';
import '../../domain/repositories/rf_reposicion_repository.dart';
import '../utils/rf_linea_stock.dart';

class RfAlmacenState extends Equatable {
  const RfAlmacenState({
    this.carga = CargaJefatura.cargando,
    this.lineas = const <RfLineaStock>[],
    this.vehiculos = const <VehiculoEntity>[],
    this.movimientos = const <MovimientoAlmacenEntity>[],
    this.soloAtencion = false,
    this.transfiriendo = false,
    this.error,
  });

  final CargaJefatura carga;
  final List<RfLineaStock> lineas;

  /// Destinos posibles de una transferencia (vehículos no dados de baja)
  final List<VehiculoEntity> vehiculos;

  /// Últimos movimientos del almacén
  final List<MovimientoAlmacenEntity> movimientos;

  /// Filtro: solo stock bajo o caducidad ≤30 días
  final bool soloAtencion;
  final bool transfiriendo;
  final String? error;

  /// true si [linea] es (o caduca el mismo día que) el lote que antes caduca de su producto en su almacén.
  /// Si no lo es, transferirlo exige motivo (FEFO).
  bool esFefo(RfLineaStock linea) {
    final List<StockEntity> candidatos = lineas
        .map((RfLineaStock l) => l.stock)
        .where(
          (StockEntity s) =>
              s.idProducto == linea.stock.idProducto &&
              s.idAlmacen == linea.stock.idAlmacen &&
              !s.caducado &&
              s.cantidadDisponible > 0,
        )
        .toList();
    final List<DateTime> fechas = candidatos.map((StockEntity s) => s.fechaCaducidad).whereType<DateTime>().toList()
      ..sort();
    final DateTime? primera = fechas.isEmpty ? null : fechas.first;
    final DateTime? propia = linea.stock.fechaCaducidad;
    if (primera == null) {
      return true;
    }
    return propia != null && !propia.isAfter(primera);
  }

  List<RfLineaStock> get visibles =>
      soloAtencion ? lineas.where((RfLineaStock l) => l.requiereAtencion).toList() : lineas;

  RfAlmacenState copyWith({
    CargaJefatura? carga,
    List<RfLineaStock>? lineas,
    List<VehiculoEntity>? vehiculos,
    List<MovimientoAlmacenEntity>? movimientos,
    bool? soloAtencion,
    bool? transfiriendo,
    String? error,
  }) {
    return RfAlmacenState(
      carga: carga ?? this.carga,
      lineas: lineas ?? this.lineas,
      vehiculos: vehiculos ?? this.vehiculos,
      movimientos: movimientos ?? this.movimientos,
      soloAtencion: soloAtencion ?? this.soloAtencion,
      transfiriendo: transfiriendo ?? this.transfiriendo,
      error: error,
    );
  }

  @override
  List<Object?> get props => <Object?>[carga, lineas, vehiculos, movimientos, soloAtencion, transfiriendo, error];
}

/// Stock del almacén por lote y transferencias a vehículo
class RfAlmacenCubit extends Cubit<RfAlmacenState> {
  RfAlmacenCubit(this._almacen, this._flota, this._reposicion) : super(const RfAlmacenState());

  final RfAlmacenRepository _almacen;
  final RfFlotaRepository _flota;
  final RfReposicionRepository _reposicion;

  Future<void> cargar() async {
    try {
      final List<Object> r = await Future.wait<Object>(<Future<Object>>[
        _almacen.getStock(),
        _almacen.getProductos(),
        _flota.getVehiculos(),
      ]);
      final List<VehiculoEntity> vehiculos = (r[2] as List<VehiculoEntity>)
          .where((VehiculoEntity v) => v.estado != VehiculoEstado.baja)
          .toList();
      emit(
        state.copyWith(
          carga: CargaJefatura.listo,
          lineas: lineasStock(r[0] as List<StockEntity>, r[1] as List<ProductoEntity>),
          vehiculos: vehiculos,
        ),
      );
      await _cargarMovimientos();
    } catch (e) {
      debugPrint('❌ [RfAlmacenCubit] Error al cargar: $e');
      emit(state.copyWith(carga: CargaJefatura.error, error: 'No se ha podido cargar el almacén.'));
    }
  }

  /// El registro es informativo: si falla, el stock sigue siendo usable
  Future<void> _cargarMovimientos() async {
    try {
      emit(state.copyWith(movimientos: await _almacen.getMovimientos()));
    } catch (e) {
      debugPrint('⚠️ [RfAlmacenCubit] Movimientos no disponibles: $e');
    }
  }

  void alternarFiltro() => emit(state.copyWith(soloAtencion: !state.soloAtencion));

  /// Transfiere [cantidad] del lote al vehículo. Devuelve null si va bien o el mensaje de error.
  Future<String?> transferir({
    required RfLineaStock linea,
    required VehiculoEntity vehiculo,
    required int cantidad,
    String? motivoNoFefo,
  }) async {
    emit(state.copyWith(transfiriendo: true));
    try {
      await _reposicion.transferir(
        stockId: linea.stock.id,
        vehiculoId: vehiculo.id,
        cantidad: cantidad,
        motivoNoFefo: motivoNoFefo,
      );
      emit(state.copyWith(transfiriendo: false));
      await cargar();
      return null;
    } catch (e) {
      debugPrint('❌ [RfAlmacenCubit] Error al transferir: $e');
      emit(state.copyWith(transfiriendo: false));
      return ErrorMapper.mensaje(e, accion: 'transferir el material');
    }
  }
}
