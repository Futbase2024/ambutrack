import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/repeticion/copiar_semana.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/repeticion/repetir_turno.dart';
import 'package:ambutrack_web/features/cuadrante/excepciones_festivos/domain/repositories/excepcion_festivo_repository.dart';
import 'package:ambutrack_web/features/turnos/data/services/indisponibilidad_personal_loader.dart';
import 'package:ambutrack_web/features/turnos/domain/services/turno_ausencias_checker.dart';
import 'package:flutter/foundation.dart';

/// Repetir un turno o copiar semanas: carga datos, planifica, crea y deshace
class RepetirTurnoService {
  RepetirTurnoService() : _turnos = TurnoDataSourceFactory.createSupabase();

  final TurnoDataSource _turnos;

  /// Calcula en qué días repetir [origen] según [opciones]
  Future<PlanRepeticion> planificar(TurnoEntity origen, OpcionesRepeticion opciones) async {
    final DateTime desde = DateTime(opciones.desde.year, opciones.desde.month, opciones.desde.day);
    // +1 día: turnos nocturnos del último día que ocupan vehículo de madrugada
    final DateTime hasta = DateTime(opciones.hasta.year, opciones.hasta.month, opciones.hasta.day + 1, 23, 59, 59);

    final List<Object> datos = await Future.wait<Object>(<Future<Object>>[
      _turnos.getByDateRange(startDate: desde.subtract(const Duration(days: 1)), endDate: hasta),
      getIt<ExcepcionFestivoRepository>().getActivas(),
      IndisponibilidadPersonalLoader().cargarDePersonal(origen.idPersonal),
    ]);

    final PlanRepeticion plan = RepetirTurno.planificar(
      origen: origen,
      opciones: opciones,
      turnosRango: datos[0] as List<TurnoEntity>,
      festivos: datos[1] as List<ExcepcionFestivoEntity>,
      ausencias: datos[2] as List<PeriodoIndisponibilidad>,
    );
    debugPrint(
      '🔁 RepetirTurno: ${plan.turnos.length} días · festivos ${plan.festivos.length} · '
      'ocupados ${plan.ocupados} · ausencias ${plan.ausencias} · sin vehículo ${plan.sinVehiculo}',
    );
    return plan;
  }

  /// Copia la semana de [lunesOrigen] a cada semana de [lunesDestino].
  /// [idPersonal] null = todo el personal.
  Future<PlanRepeticion> planificarSemanas({
    required DateTime lunesOrigen,
    required List<DateTime> lunesDestino,
    required bool saltarFestivos,
    List<String>? idPersonal,
  }) async {
    final List<DateTime> destinos = List<DateTime>.of(lunesDestino)..sort();
    final DateTime lunes = DateTime(lunesOrigen.year, lunesOrigen.month, lunesOrigen.day);
    final DateTime finSemana = DateTime(lunes.year, lunes.month, lunes.day + 6, 23, 59, 59);
    final DateTime primero = DateTime(destinos.first.year, destinos.first.month, destinos.first.day - 1);
    final DateTime ultimo = DateTime(destinos.last.year, destinos.last.month, destinos.last.day + 8);

    final List<Object> datos = await Future.wait<Object>(<Future<Object>>[
      _turnos.getByDateRange(startDate: lunes, endDate: finSemana),
      _turnos.getByDateRange(startDate: primero, endDate: ultimo),
      getIt<ExcepcionFestivoRepository>().getActivas(),
      IndisponibilidadPersonalLoader().cargarEnRango(desde: primero, hasta: ultimo),
    ]);
    final List<TurnoEntity> origen = (datos[0] as List<TurnoEntity>)
        .where((TurnoEntity t) => idPersonal == null || idPersonal.contains(t.idPersonal))
        .toList();

    final PlanRepeticion plan = CopiarSemana.planificar(
      lunesOrigen: lunes,
      lunesDestino: destinos,
      turnosOrigen: origen,
      saltarFestivos: saltarFestivos,
      turnosDestino: datos[1] as List<TurnoEntity>,
      festivos: datos[2] as List<ExcepcionFestivoEntity>,
      ausencias: datos[3] as List<PeriodoIndisponibilidad>,
    );
    debugPrint(
      '📋 CopiarSemana: ${origen.length} turnos origen → ${destinos.length} semanas · ${plan.turnos.length} a crear',
    );
    return plan;
  }

  /// Copia de [origen] en [dia] (misma persona). Sin vehículo si ese día
  /// ya lo lleva otra persona en un horario solapado. No la guarda.
  Future<TurnoEntity> copiaEnDia(TurnoEntity origen, DateTime dia) async {
    final DateTime d = DateTime(dia.year, dia.month, dia.day);
    final List<TurnoEntity> delDia = await _turnos.getByDateRange(
      startDate: d.subtract(const Duration(days: 1)),
      endDate: d.add(const Duration(days: 1, hours: 23, minutes: 59)),
    );
    return RepetirTurno.copiaEn(origen, d, delDia);
  }

  /// Crea los turnos del plan en una sola inserción y devuelve sus ids
  Future<List<String>> crear(PlanRepeticion plan) async {
    final List<TurnoEntity> creados = await _turnos.createBatch(plan.turnos);
    debugPrint('✅ RepetirTurno: ${creados.length} turnos creados');
    return creados.map((TurnoEntity t) => t.id).toList();
  }

  /// Deshace una repetición: baja (soft delete) de los turnos recién creados
  Future<void> deshacer(List<String> ids) async {
    await _turnos.deleteBatch(ids);
    debugPrint('↩️ RepetirTurno: deshechos ${ids.length} turnos');
  }
}
