import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/turnos/domain/services/sugerencia_turno.dart';

/// Calcula el turno habitual de una persona a partir de su historial.
///
/// Puntuación por cada turno de una misma combinación (tipo, horas, base,
/// vehículo, dotación y función):
/// - 1 punto por aparición
/// - +[puntosMismoDia] si cae en el mismo día de la semana que el día a planificar
/// - +[puntosReciente] si es de los últimos [diasRecientes] días
abstract final class SugerenciaTurnoCalculator {
  static const int puntosMismoDia = 2;
  static const int puntosReciente = 1;
  static const int diasRecientes = 14;

  /// Días de historial que se analizan
  static const int diasHistorial = 90;

  /// Sugerencias para planificar el día [dia] con el [historial] del personal
  static SugerenciasTurno calcular(List<TurnoEntity> historial, DateTime dia) {
    final DateTime hoy = DateTime(dia.year, dia.month, dia.day);
    final List<TurnoEntity> previos = historial.where((TurnoEntity t) => _valido(t, hoy)).toList()
      ..sort((TurnoEntity a, TurnoEntity b) => b.fechaInicio.compareTo(a.fechaInicio));
    if (previos.isEmpty) {
      return SugerenciasTurno.vacia;
    }

    final Map<String, _Grupo> grupos = <String, _Grupo>{};
    for (final TurnoEntity t in previos) {
      final SugerenciaTurno s = SugerenciaTurno.desde(t);
      grupos.putIfAbsent(s.huella, () => _Grupo(t)).sumar(t, hoy);
    }

    final _Grupo mejor = grupos.values.reduce(
      (_Grupo a, _Grupo b) => b.puntos > a.puntos || (b.puntos == a.puntos && b.esMasReciente(a)) ? b : a,
    );
    final SugerenciaTurno habitual = SugerenciaTurno.desde(mejor.masReciente, veces: mejor.veces);
    final SugerenciaTurno ultimo = SugerenciaTurno.desde(previos.first);

    return SugerenciasTurno(
      habitual: habitual,
      ultimo: ultimo.huella == habitual.huella ? null : ultimo,
      total: previos.length,
    );
  }

  /// ¿Algún turno de otra persona usa el vehículo de [s] en un horario solapado?
  static bool vehiculoOcupado(SugerenciaTurno s, DateTime dia, String idPersonal, List<TurnoEntity> delDia) {
    if (s.idVehiculo == null) {
      return false;
    }
    final TurnoFechas f = TurnoFechas.de(dia, s.horaInicio, s.horaFin);
    final DateTime inicio = f.inicio.toLocal();
    final DateTime fin = f.fin.toLocal();
    return delDia.any(
      (TurnoEntity t) =>
          t.activo &&
          t.idPersonal != idPersonal &&
          t.idVehiculo == s.idVehiculo &&
          t.inicioReal.isBefore(fin) &&
          inicio.isBefore(t.finReal),
    );
  }

  /// Turno activo, validado, con horas y anterior al día a planificar
  static bool _valido(TurnoEntity t, DateTime hoy) {
    return t.activo &&
        !t.pendienteValidacion &&
        t.horaInicio.isNotEmpty &&
        t.horaFin.isNotEmpty &&
        t.fechaInicio.toLocal().isBefore(hoy) &&
        !t.fechaInicio.toLocal().isBefore(hoy.subtract(const Duration(days: diasHistorial)));
  }
}

/// Acumulador de puntos de una combinación
class _Grupo {
  _Grupo(this.masReciente);

  /// Primer turno añadido (el historial llega ordenado de más reciente a más antiguo)
  final TurnoEntity masReciente;
  int veces = 0;
  int puntos = 0;

  void sumar(TurnoEntity t, DateTime hoy) {
    final DateTime fecha = t.fechaInicio.toLocal();
    veces++;
    puntos += 1;
    if (fecha.weekday == hoy.weekday) {
      puntos += SugerenciaTurnoCalculator.puntosMismoDia;
    }
    if (hoy.difference(fecha).inDays <= SugerenciaTurnoCalculator.diasRecientes) {
      puntos += SugerenciaTurnoCalculator.puntosReciente;
    }
  }

  bool esMasReciente(_Grupo otro) => masReciente.fechaInicio.isAfter(otro.masReciente.fechaInicio);
}
