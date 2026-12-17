import 'dart:math' as math;

import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/horario_ruta.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/ruta_compartida_modelos.dart';

/// Ordena las paradas de un vehículo que lleva a varios pacientes a la vez.
///
/// Reglas (decididas 17/12/2026):
/// - cada paciente se recoge antes de dejarlo;
/// - nunca se superan las camillas ni los asientos del vehículo;
/// - la hora de cada traslado es la de su CITA en destino (decidido 17/12): se sale
///   lo más tarde posible para que todos lleguen a su hora;
/// - nadie se recoge más de [adelantoMaxSegundos] antes de lo que tocaría yendo
///   directo a su cita: si el vehículo llega antes, espera;
/// - si no se puede salir antes (`salidaMinimaSegundos`, p. ej. desde el GPS ahora),
///   no se admite un orden que haga llegar a alguien más de [margenRetrasoSegundos]
///   tarde; si ninguno cumple, se elige el que menos retrasa y se avisa;
/// - entre los órdenes válidos: menor tiempo de conducción (sin esperas) y, a igualdad,
///   menor tiempo a bordo.
///
/// Hasta [maxExhaustivo] pacientes prueba todos los órdenes válidos (óptimo);
/// con más, inserción + reinserción (aproximación).
class OptimizadorRutaCompartida {
  const OptimizadorRutaCompartida({
    this.paradaSegundos = 300,
    this.paradaCamillaSegundos = 600,
    this.maxExhaustivo = 5,
    this.margenRetrasoSegundos = 900,
    this.adelantoMaxSegundos = 1800,
  });

  /// Lo máximo que se adelanta una recogida respecto a ir directo a la cita (30 min)
  final double adelantoMaxSegundos;

  /// Retraso máximo admitido sobre la hora de cita (15 min)
  final double margenRetrasoSegundos;

  /// Tiempo en cada parada de un paciente sentado
  final double paradaSegundos;

  /// Tiempo en cada parada de un paciente en camilla
  final double paradaCamillaSegundos;

  final int maxExhaustivo;

  RutaCompartida optimizar({
    required List<PasajeroRuta> pasajeros,
    required MatrizTiempos matriz,
    CapacidadVehiculo capacidad = CapacidadVehiculo.porDefecto,
    double? salidaMinimaSegundos,
  }) {
    final int n = pasajeros.length;
    if (matriz.tamano != 1 + 2 * n) {
      throw ArgumentError('La matriz debe ser de ${1 + 2 * n} puntos (salida + 2 por paciente)');
    }
    final List<String> avisos = <String>[];
    final _Problema p = _Problema(
      this,
      pasajeros,
      matriz,
      _capacidadUtil(pasajeros, capacidad, avisos),
      salidaMinimaSegundos,
    );
    final List<int> separado = <int>[for (int i = 0; i < n; i++) ...<int>[1 + 2 * i, 2 + 2 * i]];
    final _Evaluacion porSeparado = p.evaluar(separado, comprobarPlazas: false)!;
    if (n == 0) {
      return const RutaCompartida(paradas: <ParadaRuta>[], segundosTotales: 0, segundosPorSeparado: 0, optima: true);
    }
    final bool exhaustivo = n <= maxExhaustivo;
    final List<int> orden = exhaustivo ? _Exhaustivo(p).buscar() : _Insercion(p).buscar();
    final _Evaluacion mejor = p.evaluar(orden)!;
    final List<ParadaRuta> paradas = p.paradas(orden, mejor);
    return RutaCompartida(
      paradas: paradas,
      segundosTotales: mejor.total,
      segundosPorSeparado: porSeparado.total,
      optima: exhaustivo,
      avisos: <String>[...avisos, ...avisosHorarioRuta(paradas, mejor.salida, margen: margenRetrasoSegundos)],
      salidaSegundos: mejor.salida,
    );
  }

  /// Si un paciente no cabe ni solo (p. ej. camilla en vehículo sin camilla),
  /// se amplía la capacidad para él y se avisa: así la ruta sigue calculándose.
  CapacidadVehiculo _capacidadUtil(List<PasajeroRuta> pasajeros, CapacidadVehiculo c, List<String> avisos) {
    int camillas = c.camillas;
    int asientos = c.asientos;
    for (final PasajeroRuta x in pasajeros) {
      if (x.camillas > camillas || x.asientos > asientos) {
        avisos.add('${x.nombre ?? x.id} no cabe en el vehículo (camillas o asientos insuficientes)');
        camillas = math.max(camillas, x.camillas);
        asientos = math.max(asientos, x.asientos);
      }
    }
    return CapacidadVehiculo(camillas: camillas, asientos: asientos);
  }
}

/// Resultado de recorrer un orden de paradas
class _Evaluacion {
  const _Evaluacion(
    this.total,
    this.aBordo,
    this.llegadas, {
    this.esperas = const <double>[],
    this.salida,
    this.retrasoMax = 0,
    this.margen = 0,
  });

  final double total;

  /// Suma de los tiempos a bordo de todos los pacientes
  final double aBordo;

  /// Segundos de llegada a cada parada del orden
  final List<double> llegadas;

  /// Segundos de espera antes de cada parada
  final List<double> esperas;

  /// Hora de salida (segundos desde las 00:00) y mayor retraso sobre una cita
  final double? salida;
  final double retrasoMax;
  final double margen;

  bool get dentroDeMargen => retrasoMax <= margen + 0.5;

  bool mejorQue(_Evaluacion? otra) {
    if (otra == null) {
      return true;
    }
    const double eps = 0.5;
    if (dentroDeMargen != otra.dentroDeMargen) {
      return dentroDeMargen;
    }
    if (!dentroDeMargen && (retrasoMax - otra.retrasoMax).abs() > eps) {
      return retrasoMax < otra.retrasoMax;
    }
    return total < otra.total - eps || ((total - otra.total).abs() <= eps && aBordo < otra.aBordo - eps);
  }
}

/// Datos del cálculo. Nodo k (1…2n): pasajero (k-1)~/2, recogida si (k-1) es par.
class _Problema {
  _Problema(this.opciones, this.pasajeros, this.matriz, this.capacidad, this.salidaMinima);

  final OptimizadorRutaCompartida opciones;
  final List<PasajeroRuta> pasajeros;
  final MatrizTiempos matriz;
  final CapacidadVehiculo capacidad;

  /// No se puede salir antes de esta hora (segundos desde las 00:00); null = libre
  final double? salidaMinima;

  int get n => pasajeros.length;

  PasajeroRuta pasajeroDe(int nodo) => pasajeros[(nodo - 1) ~/ 2];

  bool esRecogida(int nodo) => (nodo - 1).isEven;

  double parada(int nodo) => pasajeroDe(nodo).camilla ? opciones.paradaCamillaSegundos : opciones.paradaSegundos;

  /// null si el orden no respeta precedencia o plazas
  _Evaluacion? evaluar(List<int> orden, {bool comprobarPlazas = true}) {
    final Set<int> recogidos = <int>{};
    int actual = 0;
    double conduccion = 0;
    int camillas = 0;
    int asientos = 0;
    for (final int nodo in orden) {
      conduccion += matriz.entre(actual, nodo) + parada(nodo);
      final PasajeroRuta x = pasajeroDe(nodo);
      final int signo = esRecogida(nodo) ? 1 : -1;
      if (esRecogida(nodo)) {
        recogidos.add(nodo);
      } else if (!recogidos.contains(nodo - 1)) {
        return null;
      }
      camillas += signo * x.camillas;
      asientos += signo * x.asientos;
      if (comprobarPlazas && (camillas > capacidad.camillas || asientos > capacidad.asientos)) {
        return null;
      }
      actual = nodo;
    }
    final HorarioRuta h = HorarioRuta.calcular(
      orden: orden,
      tiempo: matriz.entre,
      parada: parada,
      recogidaMinima: _recogidaMinima,
      cita: (int nodo) => esRecogida(nodo) ? null : pasajeroDe(nodo).citaSegundos,
      salidaMinima: salidaMinima,
    );
    final Map<int, double> recogidaEn = <int, double>{};
    double aBordo = 0;
    for (int i = 0; i < orden.length; i++) {
      if (esRecogida(orden[i])) {
        recogidaEn[orden[i]] = h.atencion[i];
      } else {
        aBordo += h.atencion[i] - recogidaEn[orden[i] - 1]!;
      }
    }
    return _Evaluacion(
      conduccion,
      aBordo,
      h.atencion,
      esperas: h.esperas,
      salida: h.salida,
      retrasoMax: h.retrasoMax,
      margen: opciones.margenRetrasoSegundos,
    );
  }

  /// Hora mínima de recogida: la de ir directo a la cita menos el adelanto máximo
  double? _recogidaMinima(int nodo) {
    final double? cita = pasajeroDe(nodo).citaSegundos;
    if (!esRecogida(nodo) || cita == null) {
      return null;
    }
    return cita - matriz.entre(nodo, nodo + 1) - parada(nodo) - opciones.adelantoMaxSegundos;
  }

  List<ParadaRuta> paradas(List<int> orden, _Evaluacion e) {
    int dentro = 0;
    return <ParadaRuta>[
      for (int i = 0; i < orden.length; i++)
        ParadaRuta(
          pasajero: pasajeroDe(orden[i]),
          esRecogida: esRecogida(orden[i]),
          llegadaSegundos: e.llegadas[i],
          esperaSegundos: e.esperas.isEmpty ? 0 : e.esperas[i],
          aBordo: dentro += esRecogida(orden[i]) ? 1 : -1,
        ),
    ];
  }
}

/// Búsqueda en profundidad con poda: óptimo exacto para pocos pacientes
class _Exhaustivo {
  _Exhaustivo(this.p);

  final _Problema p;
  List<int> _mejorOrden = const <int>[];
  _Evaluacion? _mejor;

  List<int> buscar() {
    _paso(<int>[], <int>{}, 0, 0, 0, 0);
    return _mejorOrden;
  }

  void _paso(List<int> orden, Set<int> hechos, int actual, double t, int camillas, int asientos) {
    final _Evaluacion? mejor = _mejor;
    if (mejor != null && mejor.dentroDeMargen && t > mejor.total + 0.5) {
      return; // poda: ya es peor que la mejor ruta válida encontrada
    }
    if (orden.length == 2 * p.n) {
      final _Evaluacion? e = p.evaluar(orden);
      if (e != null && e.mejorQue(_mejor)) {
        _mejor = e;
        _mejorOrden = List<int>.of(orden);
      }
      return;
    }
    for (int nodo = 1; nodo <= 2 * p.n; nodo++) {
      final bool recogida = p.esRecogida(nodo);
      if (hechos.contains(nodo) || (!recogida && !hechos.contains(nodo - 1))) {
        continue;
      }
      final PasajeroRuta x = p.pasajeroDe(nodo);
      final int signo = recogida ? 1 : -1;
      final int c = camillas + signo * x.camillas;
      final int a = asientos + signo * x.asientos;
      if (c > p.capacidad.camillas || a > p.capacidad.asientos) {
        continue;
      }
      orden.add(nodo);
      hechos.add(nodo);
      _paso(orden, hechos, nodo, t + p.matriz.entre(actual, nodo) + p.parada(nodo), c, a);
      orden.removeLast();
      hechos.remove(nodo);
    }
  }
}

/// Inserción más barata + reinserción de cada paciente hasta no mejorar
class _Insercion {
  _Insercion(this.p);

  final _Problema p;

  List<int> buscar() {
    final List<int> porCercania = List<int>.generate(p.n, (int i) => i)
      ..sort((int a, int b) => p.matriz.entre(0, 1 + 2 * a).compareTo(p.matriz.entre(0, 1 + 2 * b)));
    List<int> orden = <int>[];
    for (final int i in porCercania) {
      orden = _insertar(orden, i);
    }
    for (int vuelta = 0; vuelta < 5; vuelta++) {
      bool mejora = false;
      for (int i = 0; i < p.n; i++) {
        final List<int> sin = orden.where((int nodo) => (nodo - 1) ~/ 2 != i).toList();
        final List<int> nuevo = _insertar(sin, i);
        if (p.evaluar(nuevo)!.mejorQue(p.evaluar(orden))) {
          orden = nuevo;
          mejora = true;
        }
      }
      if (!mejora) {
        break;
      }
    }
    return orden;
  }

  /// Mejor hueco para la recogida y el destino del pasajero [i] en [orden].
  /// Siempre hay al menos uno válido: al final, recoger y dejar seguidos.
  List<int> _insertar(List<int> orden, int i) {
    final int recogida = 1 + 2 * i;
    List<int> mejorOrden = <int>[...orden, recogida, recogida + 1];
    _Evaluacion? mejor = p.evaluar(mejorOrden);
    for (int a = 0; a <= orden.length; a++) {
      for (int b = a; b <= orden.length; b++) {
        final List<int> candidato = List<int>.of(orden)
          ..insert(b, recogida + 1)
          ..insert(a, recogida);
        final _Evaluacion? e = p.evaluar(candidato);
        if (e != null && e.mejorQue(mejor)) {
          mejor = e;
          mejorOrden = candidato;
        }
      }
    }
    return mejorOrden;
  }
}
