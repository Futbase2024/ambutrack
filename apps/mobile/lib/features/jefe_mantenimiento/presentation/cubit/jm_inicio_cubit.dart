import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../responsable_farmacia/domain/repositories/rf_almacen_repository.dart';
import '../../../responsable_farmacia/presentation/utils/rf_linea_stock.dart';
import '../../domain/repositories/jm_flota_repository.dart';
import '../../domain/repositories/jm_incidencias_repository.dart';
import '../utils/jm_resumen_flota.dart';

class JmInicioState extends Equatable {
  const JmInicioState({this.carga = CargaJefatura.cargando, this.resumen, this.material, this.error});

  final CargaJefatura carga;
  final JmResumenFlota? resumen;

  /// Material del almacén que requiere atención (null si no se ha podido cargar)
  final List<RfLineaStock>? material;
  final String? error;

  @override
  List<Object?> get props => <Object?>[carga, resumen, material, error];
}

/// Inicio del jefe de mantenimiento: indicadores, urgentes, vencimientos y material
class JmInicioCubit extends Cubit<JmInicioState> {
  JmInicioCubit(this._flota, this._incidencias, this._almacen) : super(const JmInicioState());

  final JmFlotaRepository _flota;
  final JmIncidenciasRepository _incidencias;
  final RfAlmacenRepository _almacen;

  Future<void> cargar() async {
    if (state.resumen == null) {
      emit(const JmInicioState());
    }
    try {
      await _flota.refrescarAlertas().catchError((Object e) => debugPrint('⚠️ [JmInicioCubit] Alertas: $e'));
      final List<Object?> r = await Future.wait<Object?>(<Future<Object?>>[
        _flota.getVehiculos(),
        _incidencias.getAll(),
        _flota.getAlertas(),
        _cargarMaterial(),
      ]);
      emit(
        JmInicioState(
          carga: CargaJefatura.listo,
          resumen: JmResumenFlota.calcular(
            vehiculos: r[0]! as List<VehiculoEntity>,
            incidencias: r[1]! as List<IncidenciaVehiculoEntity>,
            alertas: r[2]! as List<AlertaMantenimientoEntity>,
          ),
          material: r[3] as List<RfLineaStock>?,
        ),
      );
    } catch (e) {
      debugPrint('❌ [JmInicioCubit] Error al cargar: $e');
      emit(
        JmInicioState(
          carga: CargaJefatura.error,
          resumen: state.resumen,
          material: state.material,
          error: 'No se ha podido cargar la flota.',
        ),
      );
    }
  }

  /// Material con caducidad ≤30 días o stock bajo; si falla, el Inicio se carga sin la sección
  Future<List<RfLineaStock>?> _cargarMaterial() async {
    try {
      final List<Object> r = await Future.wait<Object>(<Future<Object>>[_almacen.getStock(), _almacen.getProductos()]);
      return materialQueRequiereAtencion(lineasStock(r[0] as List<StockEntity>, r[1] as List<ProductoEntity>));
    } catch (e) {
      debugPrint('⚠️ [JmInicioCubit] Material: $e');
      return null;
    }
  }
}

/// Caducados y próximos a caducar primero (por días), después el stock bajo
List<RfLineaStock> materialQueRequiereAtencion(List<RfLineaStock> lineas) {
  int clave(RfLineaStock l) {
    final int? d = l.diasCaducidad;
    return (d != null && d <= 30) ? d : 1000;
  }

  return lineas.where((RfLineaStock l) => l.requiereAtencion && l.stock.cantidadActual > 0).toList()
    ..sort((RfLineaStock a, RfLineaStock b) => clave(a).compareTo(clave(b)));
}
