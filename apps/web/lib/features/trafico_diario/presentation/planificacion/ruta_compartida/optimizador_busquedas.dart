part of 'optimizador_ruta_compartida.dart';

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
