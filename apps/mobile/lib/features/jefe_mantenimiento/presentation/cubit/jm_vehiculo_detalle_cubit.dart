import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/jm_flota_repository.dart';
import '../../domain/repositories/jm_incidencias_repository.dart';
import 'jm_inicio_cubit.dart';

class JmVehiculoDetalleState extends Equatable {
  const JmVehiculoDetalleState({
    this.carga = JmCarga.cargando,
    this.vehiculo,
    this.incidencias = const <IncidenciaVehiculoEntity>[],
    this.alertas = const <AlertaMantenimientoEntity>[],
    this.error,
  });

  final JmCarga carga;
  final VehiculoEntity? vehiculo;
  final List<IncidenciaVehiculoEntity> incidencias;

  /// Alertas abiertas del vehículo (ITV, seguro, revisiones...), más urgentes primero
  final List<AlertaMantenimientoEntity> alertas;
  final String? error;

  @override
  List<Object?> get props => <Object?>[carga, vehiculo, incidencias, alertas, error];
}

/// Ficha de un vehículo: datos, vencimientos e incidencias
class JmVehiculoDetalleCubit extends Cubit<JmVehiculoDetalleState> {
  JmVehiculoDetalleCubit(this._flota, this._incidencias) : super(const JmVehiculoDetalleState());

  final JmFlotaRepository _flota;
  final JmIncidenciasRepository _incidencias;

  Future<void> cargar(String id) async {
    try {
      final List<Object?> r = await Future.wait<Object?>(<Future<Object?>>[
        _flota.getVehiculo(id),
        _incidencias.getByVehiculoId(id),
        _flota.getAlertas(),
      ]);
      final VehiculoEntity? vehiculo = r[0] as VehiculoEntity?;
      if (vehiculo == null) {
        emit(const JmVehiculoDetalleState(carga: JmCarga.error, error: 'El vehículo no existe.'));
        return;
      }
      final List<AlertaMantenimientoEntity> alertas =
          (r[2]! as List<AlertaMantenimientoEntity>)
              .where((AlertaMantenimientoEntity a) => a.abierta && a.vehiculoId == id)
              .toList()
            ..sort((AlertaMantenimientoEntity a, AlertaMantenimientoEntity b) => a.urgencia.compareTo(b.urgencia));
      emit(
        JmVehiculoDetalleState(
          carga: JmCarga.listo,
          vehiculo: vehiculo,
          incidencias: r[1]! as List<IncidenciaVehiculoEntity>,
          alertas: alertas,
        ),
      );
    } catch (e) {
      debugPrint('❌ [JmVehiculoDetalleCubit] Error al cargar $id: $e');
      emit(const JmVehiculoDetalleState(carga: JmCarga.error, error: 'No se ha podido cargar el vehículo.'));
    }
  }
}
