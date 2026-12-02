import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/features/turnos/domain/repositories/turnos_repository.dart';
import 'package:ambutrack_web/features/turnos/domain/services/sugerencia_turno.dart';
import 'package:ambutrack_web/features/turnos/domain/services/sugerencia_turno_calculator.dart';
import 'package:flutter/foundation.dart';

/// Carga el historial reciente del personal y calcula sus turnos sugeridos
/// para un día, marcando si el vehículo sugerido ya está ocupado ese día.
class SugerenciaTurnoLoader {
  SugerenciaTurnoLoader([TurnosRepository? repository]) : _repository = repository ?? getIt<TurnosRepository>();

  final TurnosRepository _repository;

  /// Nunca lanza: ante un error devuelve [SugerenciasTurno.vacia]
  Future<SugerenciasTurno> cargar({required String idPersonal, required DateTime dia}) async {
    final DateTime d = DateTime(dia.year, dia.month, dia.day);
    try {
      final List<List<TurnoEntity>> r = await Future.wait(<Future<List<TurnoEntity>>>[
        _repository.getByPersonal(
          idPersonal,
          desde: d.subtract(const Duration(days: SugerenciaTurnoCalculator.diasHistorial)),
        ),
        // Margen de ±1 día (zonas horarias / noches); el solape real se calcula con las horas
        _repository.getByDateRange(
          startDate: d.subtract(const Duration(days: 1)),
          endDate: d.add(const Duration(days: 2)),
        ),
      ]);
      final SugerenciasTurno s = SugerenciaTurnoCalculator.calcular(r[0], d);
      final SugerenciasTurno resultado = SugerenciasTurno(
        habitual: _marcar(s.habitual, d, idPersonal, r[1]),
        ultimo: _marcar(s.ultimo, d, idPersonal, r[1]),
        total: s.total,
      );
      debugPrint('💡 Sugerencias turno ($idPersonal): ${resultado.total} turnos analizados, '
          'habitual=${resultado.habitual?.huella ?? '-'}');
      return resultado;
    } catch (e) {
      debugPrint('❌ Error al calcular sugerencias de turno: $e');
      return SugerenciasTurno.vacia;
    }
  }

  SugerenciaTurno? _marcar(SugerenciaTurno? s, DateTime dia, String idPersonal, List<TurnoEntity> delDia) {
    if (s == null) {
      return null;
    }
    return s.conVehiculoOcupado(ocupado: SugerenciaTurnoCalculator.vehiculoOcupado(s, dia, idPersonal, delDia));
  }
}
