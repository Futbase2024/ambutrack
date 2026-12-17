import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/error_mapper.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../domain/repositories/rf_flota_repository.dart';
import '../../domain/repositories/rf_reposicion_repository.dart';

class RfVehiculoState extends Equatable {
  const RfVehiculoState({
    this.carga = CargaJefatura.cargando,
    this.vehiculo,
    this.dotacion = const <StockVehiculoEntity>[],
    this.botellas = const <BotellaOxigenoEntity>[],
    this.procesando = false,
    this.error,
  });

  final CargaJefatura carga;
  final VehiculoEntity? vehiculo;

  /// Dotación del vehículo (equipamiento sanitario y documentos)
  final List<StockVehiculoEntity> dotacion;

  /// Botellas de gas con su última lectura
  final List<BotellaOxigenoEntity> botellas;
  final bool procesando;
  final String? error;

  RfVehiculoState copyWith({
    CargaJefatura? carga,
    VehiculoEntity? vehiculo,
    List<StockVehiculoEntity>? dotacion,
    List<BotellaOxigenoEntity>? botellas,
    bool? procesando,
    String? error,
  }) {
    return RfVehiculoState(
      carga: carga ?? this.carga,
      vehiculo: vehiculo ?? this.vehiculo,
      dotacion: dotacion ?? this.dotacion,
      botellas: botellas ?? this.botellas,
      procesando: procesando ?? this.procesando,
      error: error,
    );
  }

  @override
  List<Object?> get props => <Object?>[carga, vehiculo, dotacion, botellas, procesando, error];
}

/// Ficha sanitaria de un vehículo: botellas de oxígeno, dotación y lotes (la ITS la carga su propia sección)
class RfVehiculoCubit extends Cubit<RfVehiculoState> {
  RfVehiculoCubit(this._flota, this._reposicion) : super(const RfVehiculoState());

  final RfFlotaRepository _flota;
  final RfReposicionRepository _reposicion;

  Future<void> cargar(String id) async {
    try {
      final List<Object?> r = await Future.wait<Object?>(<Future<Object?>>[
        _flota.getVehiculo(id),
        _flota.getDotacion(id),
        _botellas(id),
      ]);
      final VehiculoEntity? vehiculo = r[0] as VehiculoEntity?;
      if (vehiculo == null) {
        emit(const RfVehiculoState(carga: CargaJefatura.error, error: 'El vehículo no existe.'));
        return;
      }
      emit(
        RfVehiculoState(
          carga: CargaJefatura.listo,
          vehiculo: vehiculo,
          dotacion: r[1]! as List<StockVehiculoEntity>,
          botellas: r[2]! as List<BotellaOxigenoEntity>,
        ),
      );
    } catch (e) {
      debugPrint('❌ [RfVehiculoCubit] Error al cargar $id: $e');
      emit(const RfVehiculoState(carga: CargaJefatura.error, error: 'No se ha podido cargar el vehículo.'));
    }
  }

  /// El oxígeno es complementario: si falla, la ficha sigue mostrando la dotación
  Future<List<BotellaOxigenoEntity>> _botellas(String id) async {
    try {
      return await _flota.getBotellas(id);
    } catch (e) {
      debugPrint('⚠️ [RfVehiculoCubit] Sin estado de oxígeno de $id: $e');
      return const <BotellaOxigenoEntity>[];
    }
  }

  /// Botellas llenas del almacén para el mismo producto, en orden FEFO
  Future<List<LoteAlmacenEntity>> lotesAlmacen(String productoId) => _reposicion.getLotesAlmacen(productoId);

  /// Sustituye una botella: la vacía sale a recarga y entra una llena del almacén. Devuelve el error o null
  Future<String?> cambiarBotella(BotellaOxigenoEntity botella, LoteAlmacenEntity llena, {String? motivoNoFefo}) async {
    final VehiculoEntity? v = state.vehiculo;
    if (v == null || state.procesando) {
      return null;
    }
    emit(state.copyWith(procesando: true));
    try {
      await _reposicion.cambiarBotella(
        stockVehiculoId: botella.stockVehiculoId,
        posicion: botella.posicion,
        stockId: llena.stockId,
        motivoNoFefo: motivoNoFefo,
      );
      emit(state.copyWith(procesando: false));
      await cargar(v.id);
      return null;
    } catch (e) {
      debugPrint('❌ [RfVehiculoCubit] Error al cambiar botella: $e');
      emit(state.copyWith(procesando: false));
      return ErrorMapper.mensaje(e, accion: 'cambiar la botella');
    }
  }
}
