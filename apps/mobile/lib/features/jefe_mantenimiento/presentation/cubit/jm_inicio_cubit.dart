import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../domain/repositories/jm_flota_repository.dart';
import '../../domain/repositories/jm_incidencias_repository.dart';
import '../utils/jm_resumen_flota.dart';

class JmInicioState extends Equatable {
  const JmInicioState({this.carga = CargaJefatura.cargando, this.resumen, this.error});

  final CargaJefatura carga;
  final JmResumenFlota? resumen;
  final String? error;

  @override
  List<Object?> get props => <Object?>[carga, resumen, error];
}

/// Inicio del jefe de mantenimiento: indicadores, urgentes y vencimientos
class JmInicioCubit extends Cubit<JmInicioState> {
  JmInicioCubit(this._flota, this._incidencias) : super(const JmInicioState());

  final JmFlotaRepository _flota;
  final JmIncidenciasRepository _incidencias;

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
      ]);
      emit(
        JmInicioState(
          carga: CargaJefatura.listo,
          resumen: JmResumenFlota.calcular(
            vehiculos: r[0] as List<VehiculoEntity>,
            incidencias: r[1] as List<IncidenciaVehiculoEntity>,
            alertas: r[2] as List<AlertaMantenimientoEntity>,
          ),
        ),
      );
    } catch (e) {
      debugPrint('❌ [JmInicioCubit] Error al cargar: $e');
      emit(
        JmInicioState(carga: CargaJefatura.error, resumen: state.resumen, error: 'No se ha podido cargar la flota.'),
      );
    }
  }
}
