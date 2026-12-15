import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

import 'mi_cuadrante_state.dart';

/// Un día del cuadrante: fecha (00:00 local), sus turnos (vacío = libre) y,
/// si no se trabaja por una ausencia, su motivo
class DiaCuadrante {
  const DiaCuadrante({required this.fecha, required this.turnos, this.motivoAusencia});

  final DateTime fecha;
  final List<TurnoEntity> turnos;
  final String? motivoAusencia;

  bool get libre => turnos.isEmpty;
}

/// Semana del cuadrante (lunes a domingo, recortada al rango visible)
class SemanaCuadrante {
  const SemanaCuadrante({required this.lunes, required this.dias});

  final DateTime lunes;
  final List<DiaCuadrante> dias;

  DateTime get domingo => DateTime(lunes.year, lunes.month, lunes.day + 6);

  int get numTurnos => dias.fold<int>(0, (int acc, DiaCuadrante d) => acc + d.turnos.length);

  Duration get horas => horasDe(dias.expand((DiaCuadrante d) => d.turnos));
}

/// Duración real del turno (cruza medianoche si la hora de fin es menor)
Duration duracionTurno(TurnoEntity t) => t.finReal.difference(t.inicioReal);

/// "8 h" / "7 h 30 min"
String formatoDuracion(Duration d) {
  final int h = d.inMinutes ~/ 60;
  final int m = d.inMinutes % 60;
  if (m == 0) {
    return '$h h';
  }
  return h == 0 ? '$m min' : '$h h $m min';
}

/// Total de horas de una lista de turnos
Duration horasDe(Iterable<TurnoEntity> turnos) =>
    turnos.fold<Duration>(Duration.zero, (Duration acc, TurnoEntity t) => acc + duracionTurno(t));

/// Periodo [desde, hasta) — hasta exclusivo
class RangoCuadrante {
  const RangoCuadrante(this.desde, this.hasta);

  final DateTime desde;
  final DateTime hasta;

  bool contiene(DateTime d) => !d.isBefore(desde) && d.isBefore(hasta);
}

/// Periodo de la vista que contiene a [ancla]
RangoCuadrante rangoDe(VistaCuadrante vista, DateTime ancla) => switch (vista) {
      VistaCuadrante.semana => RangoCuadrante(
          lunesDe(ancla),
          DateTime(lunesDe(ancla).year, lunesDe(ancla).month, lunesDe(ancla).day + 7),
        ),
      VistaCuadrante.mes => RangoCuadrante(DateTime(ancla.year, ancla.month), DateTime(ancla.year, ancla.month + 1)),
      VistaCuadrante.anio => RangoCuadrante(DateTime(ancla.year), DateTime(ancla.year + 1)),
    };

/// Mismo punto del periodo anterior (-1) o siguiente (+1)
DateTime desplazar(VistaCuadrante vista, DateTime ancla, int paso) => switch (vista) {
      VistaCuadrante.semana => DateTime(ancla.year, ancla.month, ancla.day + 7 * paso),
      VistaCuadrante.mes => DateTime(ancla.year, ancla.month + paso),
      VistaCuadrante.anio => DateTime(ancla.year + paso),
    };

DateTime soloDia(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime lunesDe(DateTime d) => DateTime(d.year, d.month, d.day - (d.weekday - DateTime.monday));

/// Turno en curso o, si no hay, el siguiente que empieza
TurnoEntity? turnoActualOProximo(List<TurnoEntity> turnos, DateTime ahora) {
  for (final TurnoEntity t in turnos) {
    if (t.finReal.isAfter(ahora)) {
      return t;
    }
  }
  return null;
}

/// Construye las semanas entre [desde] y [hasta] (ambos inclusive) con todos
/// los días, tengan turno o sean libres
List<SemanaCuadrante> construirSemanas(
  Map<DateTime, List<TurnoEntity>> porDia, {
  required DateTime desde,
  required DateTime hasta,
  String? Function(DateTime dia)? motivoDe,
}) {
  final DateTime fin = soloDia(hasta);
  final List<SemanaCuadrante> semanas = <SemanaCuadrante>[];
  DateTime lunes = lunesDe(soloDia(desde));
  while (!lunes.isAfter(fin)) {
    final List<DiaCuadrante> dias = <DiaCuadrante>[];
    for (int i = 0; i < 7; i++) {
      final DateTime dia = DateTime(lunes.year, lunes.month, lunes.day + i);
      if (dia.isBefore(soloDia(desde)) || dia.isAfter(fin)) {
        continue;
      }
      dias.add(DiaCuadrante(
        fecha: dia,
        turnos: porDia[dia] ?? const <TurnoEntity>[],
        motivoAusencia: motivoDe?.call(dia),
      ));
    }
    semanas.add(SemanaCuadrante(lunes: lunes, dias: dias));
    lunes = DateTime(lunes.year, lunes.month, lunes.day + 7);
  }
  return semanas;
}
