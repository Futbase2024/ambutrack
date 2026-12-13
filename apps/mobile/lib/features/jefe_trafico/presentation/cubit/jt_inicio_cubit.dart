import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';
import '../../domain/repositories/jt_incidencias_repository.dart';
import '../../domain/repositories/jt_recursos_repository.dart';
import '../../domain/repositories/jt_traslados_repository.dart';
import '../utils/jt_resumen_dia.dart';

class JtInicioState extends Equatable {
  const JtInicioState({this.carga = CargaJefatura.cargando, this.resumen, this.error});

  final CargaJefatura carga;
  final JtResumenDia? resumen;
  final String? error;

  @override
  List<Object?> get props => <Object?>[carga, resumen, error];
}

/// Inicio del modo Tráfico: traslados de hoy por estado, incidencias y flota en servicio
class JtInicioCubit extends Cubit<JtInicioState> {
  JtInicioCubit(this._traslados, this._incidencias, this._recursos) : super(const JtInicioState());

  final JtTrasladosRepository _traslados;
  final JtIncidenciasRepository _incidencias;
  final JtRecursosRepository _recursos;

  Future<void> cargar() async {
    try {
      final List<Object> r = await Future.wait<Object>(<Future<Object>>[
        _traslados.getByFecha(DateTime.now()),
        _incidencias.getPendientes(),
        _recursos.getVehiculos(),
        _recursos.getUltimasUbicaciones().catchError((Object e) {
          debugPrint('⚠️ [JtInicioCubit] Sin posiciones GPS: $e');
          return <UbicacionVehiculoEntity>[];
        }),
      ]);
      if (isClosed) {
        return;
      }
      emit(
        JtInicioState(
          carga: CargaJefatura.listo,
          resumen: JtResumenDia.calcular(
            traslados: r[0] as List<TrasladoEntity>,
            incidencias: r[1] as List<IncidenciaTrasladoEntity>,
            etiquetas: etiquetasVehiculos(r[2] as List<VehiculoEntity>),
            ubicaciones: r[3] as List<UbicacionVehiculoEntity>,
          ),
        ),
      );
    } catch (e) {
      debugPrint('❌ [JtInicioCubit] Error al cargar: $e');
      if (!isClosed) {
        emit(
          JtInicioState(
            carga: CargaJefatura.error,
            resumen: state.resumen,
            error: 'No se ha podido cargar el resumen del día.',
          ),
        );
      }
    }
  }
}
