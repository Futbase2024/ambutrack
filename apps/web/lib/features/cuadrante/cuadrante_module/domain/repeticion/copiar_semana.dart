import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/repeticion/repetir_turno.dart';
import 'package:ambutrack_web/features/turnos/domain/services/sugerencia_turno.dart';
import 'package:ambutrack_web/features/turnos/domain/services/turno_ausencias_checker.dart';

/// Copia los turnos de una semana (lunes a domingo) a otras semanas,
/// cada turno al mismo día de la semana. Nunca duplica: si la persona ya
/// tiene un turno que se solapa, ese se salta. También salta ausencias y,
/// si se pide, festivos. Vehículo ocupado por otra persona → sin vehículo.
abstract final class CopiarSemana {
  static PlanRepeticion planificar({
    required DateTime lunesOrigen,
    required List<DateTime> lunesDestino,
    required List<TurnoEntity> turnosOrigen,
    required bool saltarFestivos,
    required List<ExcepcionFestivoEntity> festivos,
    required List<TurnoEntity> turnosDestino,
    required List<PeriodoIndisponibilidad> ausencias,
  }) {
    final DateTime lunes = _soloFecha(lunesOrigen);
    final List<TurnoEntity> nuevos = <TurnoEntity>[];
    final Set<String> festivosOmitidos = <String>{};
    int ocupados = 0;
    int conAusencia = 0;
    int sinVehiculo = 0;

    for (final DateTime destino in lunesDestino) {
      for (final TurnoEntity origen in _deLaSemana(turnosOrigen, lunes)) {
        final DateTime dia = _mismoDiaEn(origen, lunes, _soloFecha(destino));
        final String? festivo = saltarFestivos ? RepetirTurno.festivoEn(dia, festivos) : null;
        if (festivo != null) {
          festivosOmitidos.add('${_dd(dia.day)}/${_dd(dia.month)} $festivo');
        } else if (_conAusencia(origen.idPersonal, dia, ausencias)) {
          conAusencia++;
        } else if (_seSolapaConOtro(origen, dia, turnosDestino)) {
          ocupados++;
        } else {
          final TurnoEntity nuevo = RepetirTurno.copiaEn(origen, dia, turnosDestino);
          if (origen.idVehiculo != null && nuevo.idVehiculo == null) {
            sinVehiculo++;
          }
          nuevos.add(nuevo);
        }
      }
    }

    return PlanRepeticion(
      turnos: nuevos,
      festivos: festivosOmitidos.toList(),
      ocupados: ocupados,
      ausencias: conAusencia,
      sinVehiculo: sinVehiculo,
    );
  }

  /// Turnos activos que empiezan entre [lunes] y el domingo siguiente
  /// (descarta el nocturno del domingo anterior que acaba el lunes)
  static Iterable<TurnoEntity> _deLaSemana(List<TurnoEntity> turnos, DateTime lunes) {
    final DateTime lunesSiguiente = DateTime(lunes.year, lunes.month, lunes.day + 7);
    return turnos.where((TurnoEntity t) {
      final DateTime d = _soloFecha(t.fechaInicio.toLocal());
      return t.activo && !d.isBefore(lunes) && d.isBefore(lunesSiguiente);
    });
  }

  /// Mismo día de la semana de [origen] en la semana de [destino] (por calendario)
  static DateTime _mismoDiaEn(TurnoEntity origen, DateTime lunes, DateTime destino) {
    // round(): con cambio de hora una semana no tiene 168 h exactas
    final int desplazamiento = (_soloFecha(origen.fechaInicio.toLocal()).difference(lunes).inHours / 24).round();
    return DateTime(destino.year, destino.month, destino.day + desplazamiento);
  }

  /// La persona ya tiene un turno que se solapa con la copia de [origen] en [dia]
  static bool _seSolapaConOtro(TurnoEntity origen, DateTime dia, List<TurnoEntity> existentes) {
    final TurnoFechas f = TurnoFechas.de(dia, origen.horaInicio, origen.horaFin);
    final DateTime inicio = f.inicio.toLocal();
    final DateTime fin = f.fin.toLocal();
    return existentes.any(
      (TurnoEntity t) =>
          t.activo && t.idPersonal == origen.idPersonal && t.inicioReal.isBefore(fin) && t.finReal.isAfter(inicio),
    );
  }

  static bool _conAusencia(String idPersonal, DateTime dia, List<PeriodoIndisponibilidad> ausencias) =>
      ausencias.any((PeriodoIndisponibilidad p) => p.idPersonal == idPersonal && p.contieneDia(dia));

  static DateTime _soloFecha(DateTime d) => DateTime(d.year, d.month, d.day);

  static String _dd(int n) => n.toString().padLeft(2, '0');
}
