import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/repeticion/repetir_turno_mes.dart';
import 'package:ambutrack_web/features/cuadrante/excepciones_festivos/domain/repositories/excepcion_festivo_repository.dart';
import 'package:ambutrack_web/features/turnos/data/services/indisponibilidad_personal_loader.dart';
import 'package:ambutrack_web/features/turnos/domain/services/turno_ausencias_checker.dart';
import 'package:flutter/foundation.dart';

/// Carga lo necesario para repetir un turno en su mes y crea los turnos
class RepetirTurnoMesService {
  RepetirTurnoMesService() : _turnos = TurnoDataSourceFactory.createSupabase();

  final TurnoDataSource _turnos;

  /// Calcula los días del mes de [origen] en los que repetirlo (desde hoy)
  Future<PlanRepeticionMes> planificar(TurnoEntity origen) async {
    final DateTime o = origen.fechaInicio.toLocal();
    final DateTime inicioMes = DateTime(o.year, o.month);
    final DateTime finMes = DateTime(o.year, o.month + 1, 0, 23, 59, 59);
    final DateTime ahora = DateTime.now();
    final DateTime hoy = DateTime(ahora.year, ahora.month, ahora.day);

    final List<Object> datos = await Future.wait<Object>(<Future<Object>>[
      _turnos.getByDateRange(startDate: inicioMes, endDate: finMes),
      getIt<ExcepcionFestivoRepository>().getActivas(),
      IndisponibilidadPersonalLoader().cargarDePersonal(origen.idPersonal),
    ]);

    final PlanRepeticionMes plan = RepetirTurnoMes.planificar(
      origen: origen,
      desde: hoy.isAfter(inicioMes) ? hoy : inicioMes,
      turnosMes: datos[0] as List<TurnoEntity>,
      festivos: datos[1] as List<ExcepcionFestivoEntity>,
      ausencias: datos[2] as List<PeriodoIndisponibilidad>,
    );
    debugPrint(
      '🔁 RepetirTurnoMes: ${plan.turnos.length} días · festivos ${plan.festivos.length} · '
      'ocupados ${plan.ocupados} · ausencias ${plan.ausencias} · sin vehículo ${plan.sinVehiculo}',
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
    return RepetirTurnoMes.copiaEn(origen, d, delDia);
  }

  /// Crea los turnos del plan en una sola inserción y devuelve sus ids
  Future<List<String>> crear(PlanRepeticionMes plan) async {
    final List<TurnoEntity> creados = await _turnos.createBatch(plan.turnos);
    debugPrint('✅ RepetirTurnoMes: ${creados.length} turnos creados');
    return creados.map((TurnoEntity t) => t.id).toList();
  }

  /// Deshace una repetición: baja (soft delete) de los turnos recién creados
  Future<void> deshacer(List<String> ids) async {
    await _turnos.deleteBatch(ids);
    debugPrint('↩️ RepetirTurnoMes: deshechos ${ids.length} turnos');
  }
}
