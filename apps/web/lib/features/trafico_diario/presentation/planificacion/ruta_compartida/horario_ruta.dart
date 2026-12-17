import 'dart:math' as math;

import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/ruta_compartida_modelos.dart';

/// Espera a partir de la cual se avisa (30 min)
const double _esperaLarga = 1800;

/// Avisos del horario: "ANTONIO llegaría 22 min tarde a su cita" (más de 1 min,
/// indicando si supera el [margen]) y esperas largas antes de una recogida
List<String> avisosHorarioRuta(List<ParadaRuta> paradas, double? salida, {required double margen}) {
  final List<String> avisos = <String>[];
  for (final ParadaRuta x in paradas) {
    final String quien = x.pasajero.nombre ?? x.pasajero.id;
    if (x.esperaSegundos > _esperaLarga) {
      avisos.add('Espera de ${(x.esperaSegundos / 60).round()} min antes de recoger a $quien: quizá convenga otro vehículo');
    }
  }
  for (final ParadaRuta x in paradas) {
    final double? cita = x.pasajero.citaSegundos;
    if (salida == null || x.esRecogida || cita == null) {
      continue;
    }
    final double retraso = salida + x.llegadaSegundos - cita;
    if (retraso > 60) {
      final String supera = retraso > margen ? ' (supera el margen de ${(margen / 60).round()} min)' : '';
      final String quien = x.pasajero.nombre ?? x.pasajero.id;
      final int min = (retraso / 60).round();
      avisos.add(
        x.pasajero.citaDesdeRecogida
            ? '$quien se recogería unos $min min más tarde de su hora$supera'
            : '$quien llegaría $min min tarde a su cita$supera',
      );
    }
  }
  return avisos;
}

/// Horario de un orden de paradas: a qué hora se atiende cada una y cuánto se espera.
///
/// - En una recogida con hora mínima (`recogidaMinima`) el vehículo espera si llega antes.
/// - Se sale lo más tarde posible sin que nadie llegue tarde a su `cita`
///   (y nunca antes de `salidaMinima`, si la hay).
class HorarioRuta {
  const HorarioRuta._({
    required this.salida,
    required this.atencion,
    required this.esperas,
    required this.retrasoMax,
  });

  factory HorarioRuta.calcular({
    required List<int> orden,
    required double Function(int desde, int hasta) tiempo,
    required double Function(int nodo) parada,
    required double? Function(int nodo) recogidaMinima,
    required double? Function(int nodo) cita,
    double? salidaMinima,
  }) {
    final List<double> minimas = <double>[
      for (final int nodo in orden)
        if (recogidaMinima(nodo) case final double m) m,
    ];
    final bool conHoras = minimas.isNotEmpty || orden.any((int n) => cita(n) != null);
    if (orden.isEmpty || !conHoras) {
      final _Simulacion s = _simular(orden, 0, tiempo, parada, recogidaMinima);
      return HorarioRuta._(salida: salidaMinima, atencion: s.atencion, esperas: s.esperas, retrasoMax: 0);
    }
    final double inicio =
        salidaMinima ?? (minimas.isEmpty ? 0 : minimas.reduce(math.min) - tiempo(0, orden.first));
    _Simulacion s = _simular(orden, inicio, tiempo, parada, recogidaMinima);
    // Retrasar la salida reduce las esperas: se retrasa todo lo que permitan las citas
    final double holgura = _holgura(orden, s, cita);
    if (holgura.isFinite && holgura > 0.5) {
      s = _simular(orden, inicio + holgura, tiempo, parada, recogidaMinima);
    }
    double retraso = 0;
    for (int i = 0; i < orden.length; i++) {
      final double? c = cita(orden[i]);
      if (c != null) {
        retraso = math.max(retraso, s.atencion[i] - c);
      }
    }
    return HorarioRuta._(
      salida: s.salida,
      atencion: <double>[for (final double a in s.atencion) a - s.salida],
      esperas: s.esperas,
      retrasoMax: retraso,
    );
  }

  /// Hora de salida en segundos desde las 00:00 (null = sin horas: todo relativo a 0)
  final double? salida;

  /// Segundos desde la salida hasta atender cada parada (tras la espera, si la hay)
  final List<double> atencion;

  /// Segundos de espera antes de cada parada
  final List<double> esperas;

  /// Mayor retraso sobre una cita (0 = todos a tiempo)
  final double retrasoMax;

  /// Cuánto se puede retrasar la salida sin que nadie llegue tarde
  /// (las esperas anteriores a cada cita absorben el retraso)
  static double _holgura(List<int> orden, _Simulacion s, double? Function(int nodo) cita) {
    double holgura = double.infinity;
    double esperado = 0;
    for (int i = 0; i < orden.length; i++) {
      esperado += s.esperas[i];
      final double? c = cita(orden[i]);
      if (c != null) {
        holgura = math.min(holgura, esperado + c - s.atencion[i]);
      }
    }
    return holgura;
  }

  static _Simulacion _simular(
    List<int> orden,
    double salida,
    double Function(int desde, int hasta) tiempo,
    double Function(int nodo) parada,
    double? Function(int nodo) recogidaMinima,
  ) {
    final List<double> atencion = <double>[];
    final List<double> esperas = <double>[];
    double reloj = salida;
    int actual = 0;
    for (final int nodo in orden) {
      reloj += tiempo(actual, nodo);
      final double? minima = recogidaMinima(nodo);
      final double espera = minima != null && minima > reloj ? minima - reloj : 0;
      reloj += espera;
      esperas.add(espera);
      atencion.add(reloj);
      reloj += parada(nodo);
      actual = nodo;
    }
    return _Simulacion(salida, atencion, esperas);
  }
}

/// Horas absolutas de una pasada
class _Simulacion {
  const _Simulacion(this.salida, this.atencion, this.esperas);

  final double salida;
  final List<double> atencion;
  final List<double> esperas;
}
