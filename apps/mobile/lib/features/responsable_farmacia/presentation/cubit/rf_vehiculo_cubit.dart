import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../domain/repositories/rf_flota_repository.dart';

class RfVehiculoState extends Equatable {
  const RfVehiculoState({
    this.carga = CargaJefatura.cargando,
    this.vehiculo,
    this.dotacion = const <StockVehiculoEntity>[],
    this.error,
  });

  final CargaJefatura carga;
  final VehiculoEntity? vehiculo;

  /// Dotación del vehículo (equipamiento sanitario y documentos)
  final List<StockVehiculoEntity> dotacion;
  final String? error;

  @override
  List<Object?> get props => <Object?>[carga, vehiculo, dotacion, error];
}

/// Ficha sanitaria de un vehículo: dotación y lotes (la ITS la carga su propia sección)
class RfVehiculoCubit extends Cubit<RfVehiculoState> {
  RfVehiculoCubit(this._flota) : super(const RfVehiculoState());

  final RfFlotaRepository _flota;

  Future<void> cargar(String id) async {
    try {
      final List<Object?> r = await Future.wait<Object?>(<Future<Object?>>[
        _flota.getVehiculo(id),
        _flota.getDotacion(id),
      ]);
      final VehiculoEntity? vehiculo = r[0] as VehiculoEntity?;
      if (vehiculo == null) {
        emit(const RfVehiculoState(carga: CargaJefatura.error, error: 'El vehículo no existe.'));
        return;
      }
      emit(
        RfVehiculoState(carga: CargaJefatura.listo, vehiculo: vehiculo, dotacion: r[1]! as List<StockVehiculoEntity>),
      );
    } catch (e) {
      debugPrint('❌ [RfVehiculoCubit] Error al cargar $id: $e');
      emit(const RfVehiculoState(carga: CargaJefatura.error, error: 'No se ha podido cargar el vehículo.'));
    }
  }
}
