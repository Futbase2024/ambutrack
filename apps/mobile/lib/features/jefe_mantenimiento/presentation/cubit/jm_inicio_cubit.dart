import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/jm_almacen_repository.dart';
import '../../domain/repositories/jm_flota_repository.dart';
import '../../domain/repositories/jm_incidencias_repository.dart';
import '../utils/jm_resumen_flota.dart';

/// Estado de carga común de las pantallas del modo
enum JmCarga { cargando, listo, error }

class JmInicioState extends Equatable {
  const JmInicioState({this.carga = JmCarga.cargando, this.resumen, this.error});

  final JmCarga carga;
  final JmResumenFlota? resumen;
  final String? error;

  @override
  List<Object?> get props => <Object?>[carga, resumen, error];
}

/// Inicio del jefe de mantenimiento: indicadores, urgentes, vencimientos y material
class JmInicioCubit extends Cubit<JmInicioState> {
  JmInicioCubit(this._flota, this._incidencias, this._almacen) : super(const JmInicioState());

  final JmFlotaRepository _flota;
  final JmIncidenciasRepository _incidencias;
  final JmAlmacenRepository _almacen;

  Future<void> cargar() async {
    if (state.resumen == null) {
      emit(const JmInicioState());
    }
    try {
      await _flota.refrescarAlertas().catchError((Object e) => debugPrint('⚠️ [JmInicioCubit] Alertas: $e'));
      final List<Object> r = await Future.wait<Object>(<Future<Object>>[
        _flota.getVehiculos(),
        _incidencias.getAll(),
        _flota.getAlertas(),
        _material(),
      ]);
      emit(
        JmInicioState(
          carga: JmCarga.listo,
          resumen: JmResumenFlota.calcular(
            vehiculos: r[0] as List<VehiculoEntity>,
            incidencias: r[1] as List<IncidenciaVehiculoEntity>,
            alertas: r[2] as List<AlertaMantenimientoEntity>,
            stock: r[3] as List<JmLineaStock>,
          ),
        ),
      );
    } catch (e) {
      debugPrint('❌ [JmInicioCubit] Error al cargar: $e');
      emit(JmInicioState(carga: JmCarga.error, resumen: state.resumen, error: 'No se ha podido cargar la flota.'));
    }
  }

  /// El almacén es secundario: si falla, Inicio se pinta sin la tarjeta de material
  Future<List<JmLineaStock>> _material() async {
    try {
      final List<Object> r = await Future.wait<Object>(<Future<Object>>[_almacen.getStock(), _almacen.getProductos()]);
      return lineasStock(r[0] as List<StockEntity>, r[1] as List<ProductoEntity>);
    } catch (e) {
      debugPrint('⚠️ [JmInicioCubit] Sin datos de almacén: $e');
      return const <JmLineaStock>[];
    }
  }
}
