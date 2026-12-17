import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';
import 'package:intl/intl.dart';

/// Aviso local a programar respecto a la hora de salida prevista
class AvisoJornada extends Equatable {
  const AvisoJornada({required this.indice, required this.cuando, required this.titulo, required this.mensaje});

  /// 0 = aviso previo, 1 = hora de salida, 2.. = repeticiones tras la salida
  final int indice;
  final DateTime cuando;
  final String titulo;
  final String mensaje;

  @override
  List<Object?> get props => <Object?>[indice, cuando, titulo, mensaje];
}

/// Calcula los avisos de fin y exceso de jornada (sin dependencias de plataforma)
///
/// Ejemplo turno 07:00-15:00, previo 10, intervalo 15, máx 6:
/// 14:50 previo · 15:00 fin · 15:15, 15:30 ... 16:30 exceso · después, uno
/// cada hora en punto respecto al fin (17:00, 18:00 ... 21:00) hasta
/// [horasRecordatorioMax], para que un olvido no quede abierto toda la tarde.
class CalculadorAvisosJornada {
  const CalculadorAvisosJornada._();

  /// Horas tras la salida prevista hasta las que se sigue recordando (cada hora)
  static const int horasRecordatorioMax = 6;

  /// Total de avisos posibles (previo + fin + repeticiones): límite de IDs
  static const int maxAvisosTotales = 2 + 24;

  static List<AvisoJornada> calcular({
    required DateTime finPrevisto,
    required ConfigJornadaEntity config,
    required DateTime ahora,
  }) {
    final DateTime fin = finPrevisto.toLocal();
    final String hora = DateFormat('HH:mm').format(fin);
    final int repeticiones = config.maxAvisos.clamp(0, maxAvisosTotales - 2);
    final int intervalo = config.intervaloMin < 5 ? 5 : config.intervaloMin;

    final List<AvisoJornada> avisos = <AvisoJornada>[
      if (config.avisoPrevioMin > 0)
        AvisoJornada(
          indice: 0,
          cuando: fin.subtract(Duration(minutes: config.avisoPrevioMin)),
          titulo: 'Tu turno termina a las $hora',
          mensaje: 'Te quedan ${config.avisoPrevioMin} min de turno. '
              'Recuerda finalizar la jornada cuando termines.',
        ),
      AvisoJornada(
        indice: 1,
        cuando: fin,
        titulo: 'Tu turno ha terminado',
        mensaje: 'Tu turno terminaba a las $hora. Si ya has terminado, finaliza la jornada en Registro horario.',
      ),
      for (int i = 1; i <= repeticiones; i++)
        AvisoJornada(
          indice: i + 1,
          cuando: fin.add(Duration(minutes: intervalo * i)),
          titulo: 'Fuera de horario: +${formatearMinutos(intervalo * i)}',
          mensaje: 'Tu turno terminaba a las $hora y sigues con la jornada abierta. '
              'Si ya has terminado, finaliza la jornada.',
        ),
    ];
    // Índices 0 (previo), 1 (fin) y 2..repeticiones+1 ya reservados aunque falte el previo
    avisos.addAll(_recordatoriosPorHora(fin, hora, intervalo * repeticiones, repeticiones + 2));
    return avisos.where((AvisoJornada a) => a.cuando.isAfter(ahora)).toList();
  }

  /// Recordatorios cada hora tras la tanda frecuente, sin pasar del rango de IDs
  static List<AvisoJornada> _recordatoriosPorHora(DateTime fin, String hora, int ultimoMin, int usados) {
    final List<AvisoJornada> avisos = <AvisoJornada>[];
    for (int h = 1; h <= horasRecordatorioMax; h++) {
      final int indice = usados + avisos.length;
      if (h * 60 <= ultimoMin) {
        continue;
      }
      if (indice >= maxAvisosTotales) {
        break;
      }
      avisos.add(AvisoJornada(
        indice: indice,
        cuando: fin.add(Duration(hours: h)),
        titulo: 'Jornada abierta: +${formatearMinutos(h * 60)}',
        mensaje: 'Tu turno terminaba a las $hora y la jornada sigue abierta. '
            'Si olvidaste fichar la salida, finaliza indicando la hora real.',
      ));
    }
    return avisos;
  }

  /// Minutos trabajados después de la hora prevista (0 si aún no se ha pasado)
  static int minutosExceso(DateTime finPrevisto, DateTime salida) {
    final int minutos = salida.difference(finPrevisto).inMinutes;
    return minutos < 0 ? 0 : minutos;
  }

  /// 45 → "45 min", 90 → "1 h 30 min"
  static String formatearMinutos(int minutos) {
    final int h = minutos ~/ 60;
    final int m = minutos % 60;
    if (h == 0) {
      return '$m min';
    }
    return m == 0 ? '$h h' : '$h h ${m.toString().padLeft(2, '0')} min';
  }
}
