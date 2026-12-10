import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/cuadrante/dotaciones/domain/repositories/dotaciones_repository.dart';
import 'package:ambutrack_web/features/cuadrante/excepciones_festivos/domain/repositories/excepcion_festivo_repository.dart';
import 'package:ambutrack_web/features/home/presentation/bloc/panel_operativo/panel_operativo_calculator.dart';
import 'package:ambutrack_web/features/home/presentation/bloc/panel_operativo/panel_operativo_state.dart';
import 'package:ambutrack_web/features/incidencias/domain/repositories/incidencia_repository.dart';
import 'package:ambutrack_web/features/servicios/servicios/domain/repositories/traslado_repository.dart';
import 'package:ambutrack_web/features/turnos/domain/repositories/plantilla_turno_repository.dart';
import 'package:ambutrack_web/features/turnos/domain/repositories/turnos_repository.dart';
import 'package:ambutrack_web/features/vehiculos/domain/repositories/vehiculo_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

/// Carga y calcula el panel de control operativo del dashboard:
/// KPI del día, servicios por hora, próximos servicios, flota y cobertura.
@injectable
class PanelOperativoCubit extends Cubit<PanelOperativoState> {
  PanelOperativoCubit(
    this._traslados,
    this._vehiculos,
    this._turnos,
    this._dotaciones,
    this._plantillas,
    this._festivos,
    this._incidencias,
  ) : super(const PanelOperativoState());

  final TrasladoRepository _traslados;
  final VehiculoRepository _vehiculos;
  final TurnosRepository _turnos;
  final DotacionesRepository _dotaciones;
  final PlantillaTurnoRepository _plantillas;
  final ExcepcionFestivoRepository _festivos;
  final IncidenciaRepository _incidencias;

  Future<void> cargar() async {
    emit(state.copyWith(status: PanelOperativoStatus.cargando));
    try {
      final DateTime ahora = DateTime.now();
      final DateTime hoy = DateTime(ahora.year, ahora.month, ahora.day);
      final DateTime manana = hoy.add(const Duration(days: 1));
      final DateTime ayer = hoy.subtract(const Duration(days: 1));

      final List<Object> d = await Future.wait<Object>(<Future<Object>>[
        _traslados.getByRangoFechas(desde: hoy, hasta: manana),
        _traslados.getByRangoFechas(desde: ayer, hasta: hoy),
        _vehiculos.getAll(),
        _opcional('turnos', () => _turnos.getByDateRange(startDate: hoy, endDate: manana)),
        _opcional('dotaciones', _dotaciones.getActivas),
        _opcional('plantillas', _plantillas.getAll),
        _opcional('festivos', _festivos.getActivas),
        _opcional('incidencias', _incidencias.getAll),
      ]);

      final PanelOperativoFuentes fuentes = PanelOperativoFuentes(
        trasladosHoy: d[0] as List<TrasladoEntity>,
        trasladosAyer: d[1] as List<TrasladoEntity>,
        vehiculos: d[2] as List<VehiculoEntity>,
        turnosHoy: d[3] as List<TurnoEntity>,
        dotaciones: d[4] as List<DotacionEntity>,
        plantillas: d[5] as List<PlantillaTurnoEntity>,
        festivos: d[6] as List<ExcepcionFestivoEntity>,
        incidencias: d[7] as List<IncidenciaEntity>,
      );
      emit(state.copyWith(
        status: PanelOperativoStatus.listo,
        datos: PanelOperativoCalculator.calcular(fuentes, ahora),
      ));
      debugPrint(
        '📊 PanelOperativo: ${fuentes.trasladosHoy.length} traslados hoy, ${fuentes.vehiculos.length} vehículos',
      );
    } catch (e) {
      debugPrint('❌ PanelOperativo: error al cargar: $e');
      emit(state.copyWith(status: PanelOperativoStatus.error, error: e.toString()));
    }
  }

  /// Fuentes secundarias: si fallan, el panel se muestra igualmente sin esa sección
  Future<List<T>> _opcional<T>(String nombre, Future<List<T>> Function() carga) async {
    try {
      return await carga();
    } catch (e) {
      debugPrint('⚠️ PanelOperativo: sin $nombre ($e)');
      return <T>[];
    }
  }
}
