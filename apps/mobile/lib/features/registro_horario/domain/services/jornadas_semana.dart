import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';

/// Nota con la que se marcan la salida/entrada de un cambio de vehículo
const String notaCambioVehiculo = 'Cambio de vehículo';

/// Una jornada fichada: de la entrada a la salida (o en curso).
///
/// Un cambio de vehículo (salida + entrada con [notaCambioVehiculo]) no corta
/// la jornada: se suma el tiempo de cada tramo.
class JornadaFichada extends Equatable {
  const JornadaFichada({required this.inicio, required this.duracion, this.fin});

  /// Primera entrada (hora local)
  final DateTime inicio;

  /// Última salida (hora local); null si la jornada sigue abierta
  final DateTime? fin;

  /// Tiempo trabajado sumando los tramos
  final Duration duracion;

  bool get enCurso => fin == null;

  @override
  List<Object?> get props => <Object?>[inicio, fin, duracion];
}

/// Jornadas y horas de la semana actual (lunes a domingo).
class JornadasSemana extends Equatable {
  const JornadasSemana({required this.jornadas, required this.horasHoy, required this.horasSemana});

  /// Agrupa [fichajes] en jornadas y se queda con las que empiezan esta semana.
  ///
  /// Una jornada cuenta en el día de su entrada. La abierta suma hasta [ahora].
  factory JornadasSemana.calcular(List<RegistroHorarioEntity> fichajes, DateTime ahora) {
    final DateTime hoy = DateTime(ahora.year, ahora.month, ahora.day);
    final DateTime lunes = inicioSemana(ahora);
    final List<JornadaFichada> semana = agrupar(fichajes, ahora)
        .where((JornadaFichada j) => !j.inicio.isBefore(lunes))
        .toList()
      ..sort((JornadaFichada a, JornadaFichada b) => b.inicio.compareTo(a.inicio));

    Duration horasHoy = Duration.zero;
    Duration horasSemana = Duration.zero;
    for (final JornadaFichada j in semana) {
      horasSemana += j.duracion;
      if (!j.inicio.isBefore(hoy)) {
        horasHoy += j.duracion;
      }
    }
    return JornadasSemana(jornadas: semana, horasHoy: horasHoy, horasSemana: horasSemana);
  }

  /// Más reciente primero
  final List<JornadaFichada> jornadas;
  final Duration horasHoy;
  final Duration horasSemana;

  /// Lunes a las 00:00 de la semana de [fecha]
  static DateTime inicioSemana(DateTime fecha) {
    final DateTime local = fecha.toLocal();
    return DateTime(local.year, local.month, local.day - (local.weekday - DateTime.monday));
  }

  /// Empareja entradas y salidas en orden cronológico
  static List<JornadaFichada> agrupar(List<RegistroHorarioEntity> fichajes, DateTime ahora) {
    final List<RegistroHorarioEntity> ordenados = List<RegistroHorarioEntity>.of(fichajes)
      ..sort((RegistroHorarioEntity a, RegistroHorarioEntity b) => a.fechaHora.compareTo(b.fechaHora));

    final List<JornadaFichada> jornadas = <JornadaFichada>[];
    DateTime? inicio;
    DateTime? tramo;
    Duration acumulado = Duration.zero;

    for (final RegistroHorarioEntity f in ordenados) {
      final DateTime hora = f.fechaHora.toLocal();
      if (f.tipo.toLowerCase() == 'entrada') {
        inicio ??= hora;
        tramo ??= hora;
        continue;
      }
      if (inicio == null || tramo == null) {
        continue; // Salida sin entrada previa en el rango
      }
      acumulado += hora.difference(tramo);
      tramo = null;
      if (f.notas != notaCambioVehiculo) {
        jornadas.add(JornadaFichada(inicio: inicio, fin: hora, duracion: acumulado));
        inicio = null;
        acumulado = Duration.zero;
      }
    }

    if (inicio != null) {
      if (tramo != null && ahora.isAfter(tramo)) {
        acumulado += ahora.difference(tramo);
      }
      jornadas.add(JornadaFichada(inicio: inicio, duracion: acumulado));
    }
    return jornadas;
  }

  @override
  List<Object?> get props => <Object?>[jornadas, horasHoy, horasSemana];
}

/// "8h 05m"
String formatHorasMinutos(Duration d) {
  final int minutos = d.isNegative ? 0 : d.inMinutes;
  return '${minutos ~/ 60}h ${(minutos % 60).toString().padLeft(2, '0')}m';
}
