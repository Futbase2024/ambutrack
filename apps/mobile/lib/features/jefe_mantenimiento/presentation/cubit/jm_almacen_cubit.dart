import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/error_mapper.dart';
import '../../domain/repositories/jm_almacen_repository.dart';
import '../../domain/repositories/jm_flota_repository.dart';
import '../../domain/repositories/jm_reposicion_repository.dart';
import '../utils/jm_resumen_flota.dart';
import 'jm_inicio_cubit.dart';

class JmAlmacenState extends Equatable {
  const JmAlmacenState({
    this.carga = JmCarga.cargando,
    this.lineas = const <JmLineaStock>[],
    this.vehiculos = const <VehiculoEntity>[],
    this.movimientos = const <MovimientoAlmacenEntity>[],
    this.soloAtencion = false,
    this.transfiriendo = false,
    this.error,
  });

  final JmCarga carga;
  final List<JmLineaStock> lineas;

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
  bool esFefo(JmLineaStock linea) {
    final List<StockEntity> candidatos = lineas
        .map((JmLineaStock l) => l.stock)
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

  List<JmLineaStock> get visibles =>
      soloAtencion ? lineas.where((JmLineaStock l) => l.requiereAtencion).toList() : lineas;

  JmAlmacenState copyWith({
    JmCarga? carga,
    List<JmLineaStock>? lineas,
    List<VehiculoEntity>? vehiculos,
    List<MovimientoAlmacenEntity>? movimientos,
    bool? soloAtencion,
    bool? transfiriendo,
    String? error,
  }) {
    return JmAlmacenState(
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
class JmAlmacenCubit extends Cubit<JmAlmacenState> {
  JmAlmacenCubit(this._almacen, this._flota, this._reposicion) : super(const JmAlmacenState());

  final JmAlmacenRepository _almacen;
  final JmFlotaRepository _flota;
  final JmReposicionRepository _reposicion;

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
          carga: JmCarga.listo,
          lineas: lineasStock(r[0] as List<StockEntity>, r[1] as List<ProductoEntity>),
          vehiculos: vehiculos,
        ),
      );
      await _cargarMovimientos();
    } catch (e) {
      debugPrint('❌ [JmAlmacenCubit] Error al cargar: $e');
      emit(state.copyWith(carga: JmCarga.error, error: 'No se ha podido cargar el almacén.'));
    }
  }

  /// El registro es informativo: si falla, el stock sigue siendo usable
  Future<void> _cargarMovimientos() async {
    try {
      emit(state.copyWith(movimientos: await _almacen.getMovimientos()));
    } catch (e) {
      debugPrint('⚠️ [JmAlmacenCubit] Movimientos no disponibles: $e');
    }
  }

  void alternarFiltro() => emit(state.copyWith(soloAtencion: !state.soloAtencion));

  /// Transfiere [cantidad] del lote al vehículo. Devuelve null si va bien o el mensaje de error.
  Future<String?> transferir({
    required JmLineaStock linea,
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
      debugPrint('❌ [JmAlmacenCubit] Error al transferir: $e');
      emit(state.copyWith(transfiriendo: false));
      return ErrorMapper.mensaje(e, accion: 'transferir el material');
    }
  }
}
