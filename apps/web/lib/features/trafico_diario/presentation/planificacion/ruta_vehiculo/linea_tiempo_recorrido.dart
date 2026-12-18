import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_vehiculo/recorrido_vehiculo.dart';
import 'package:latlong2/latlong.dart';

/// Dónde está el vehículo en cada momento: lista de marcas (hora, posición) y,
/// en lo planificado, la hora de llegada a cada parada.
///
/// - Planificada: recorre el trazado a velocidad constante, espera en cada recogida
///   hasta su hora estimada y se para unos minutos en cada parada.
/// - GPS: las posiciones reales tal cual.
class LineaTiempoRecorrido {
  const LineaTiempoRecorrido._(this._marcas, this.llegadas);

  /// Sin nada que reproducir
  const LineaTiempoRecorrido.vacia() : this._(const <(DateTime, LatLng)>[], const <DateTime>[]);

  /// [geometria] es el trazado por carretera (o las paradas en línea recta si no hay)
  factory LineaTiempoRecorrido.planificada({
    required List<LatLng> geometria,
    required List<ParadaRecorrido> paradas,
    required DateTime dia,
    double kmPorMinuto = 0.6,
    int minutosParada = 5,
  }) {
    if (paradas.isEmpty) {
      return const LineaTiempoRecorrido.vacia();
    }
    final List<LatLng> g = geometria.length >= 2 ? geometria : <LatLng>[for (final ParadaRecorrido p in paradas) p.punto];
    final List<int> indices = _indicesParadas(g, paradas);
    final List<(DateTime, LatLng)> marcas = <(DateTime, LatLng)>[];
    final List<DateTime> llegadas = <DateTime>[];
    DateTime t = paradas.first.hora ?? DateTime(dia.year, dia.month, dia.day, 8);
    for (int i = 0; i < paradas.length; i++) {
      final ParadaRecorrido p = paradas[i];
      if (i > 0) {
        for (int j = indices[i - 1] + 1; j <= indices[i]; j++) {
          t = t.add(_minutos(_km(g[j - 1], g[j]) / kmPorMinuto));
          marcas.add((t, g[j]));
        }
      }
      marcas.add((t, p.punto));
      final DateTime? h = p.hora;
      // En la recogida se espera a la hora estimada si se llega antes
      if (p.recoger && h != null && h.isAfter(t)) {
        t = h;
        marcas.add((t, p.punto));
      }
      llegadas.add(t);
      t = t.add(Duration(minutes: minutosParada));
      marcas.add((t, p.punto));
    }
    return LineaTiempoRecorrido._(marcas, llegadas);
  }

  /// Posiciones GPS reales en orden cronológico
  factory LineaTiempoRecorrido.gps(List<UbicacionVehiculoEntity> posiciones) {
    final List<UbicacionVehiculoEntity> orden = <UbicacionVehiculoEntity>[...posiciones]
      ..sort((UbicacionVehiculoEntity a, UbicacionVehiculoEntity b) => a.timestamp.compareTo(b.timestamp));
    return LineaTiempoRecorrido._(<(DateTime, LatLng)>[
      for (final UbicacionVehiculoEntity u in orden) (u.timestamp.toLocal(), LatLng(u.latitud, u.longitud)),
    ], const <DateTime>[]);
  }

  final List<(DateTime, LatLng)> _marcas;

  /// Llegada planificada a cada parada (vacío en GPS)
  final List<DateTime> llegadas;

  static const Distance _distancia = Distance();

  bool get vacia => _marcas.isEmpty;
  DateTime get inicio => _marcas.first.$1;
  DateTime get fin => _marcas.last.$1;
  List<LatLng> get trazado => <LatLng>[for (final (DateTime, LatLng) m in _marcas) m.$2];

  /// Posición a la hora [t] (interpolada entre marcas)
  LatLng? posicion(DateTime t) {
    if (_marcas.isEmpty) {
      return null;
    }
    if (!t.isAfter(inicio)) {
      return _marcas.first.$2;
    }
    if (!t.isBefore(fin)) {
      return _marcas.last.$2;
    }
    int lo = 0;
    int hi = _marcas.length - 1;
    while (hi - lo > 1) {
      final int mid = (lo + hi) >> 1;
      if (_marcas[mid].$1.isAfter(t)) {
        hi = mid;
      } else {
        lo = mid;
      }
    }
    final (DateTime ta, LatLng a) = _marcas[lo];
    final (DateTime tb, LatLng b) = _marcas[hi];
    final int total = tb.difference(ta).inMilliseconds;
    final double f = total <= 0 ? 1 : t.difference(ta).inMilliseconds / total;
    return LatLng(a.latitude + (b.latitude - a.latitude) * f, a.longitude + (b.longitude - a.longitude) * f);
  }

  /// Última parada alcanzada a la hora [t] (-1 = ninguna o GPS)
  int paradaEn(DateTime t) {
    int r = -1;
    for (int i = 0; i < llegadas.length && !llegadas[i].isAfter(t); i++) {
      r = i;
    }
    return r;
  }

  /// Punto del trazado más cercano a cada parada, siempre hacia delante
  static List<int> _indicesParadas(List<LatLng> g, List<ParadaRecorrido> paradas) {
    final List<int> r = <int>[];
    int desde = 0;
    for (final ParadaRecorrido p in paradas) {
      int mejor = desde;
      double mejorD = double.infinity;
      for (int j = desde; j < g.length; j++) {
        final double dLat = g[j].latitude - p.punto.latitude;
        final double dLng = g[j].longitude - p.punto.longitude;
        final double d = dLat * dLat + dLng * dLng;
        if (d < mejorD) {
          mejorD = d;
          mejor = j;
        }
      }
      r.add(mejor);
      desde = mejor;
    }
    return r;
  }

  static double _km(LatLng a, LatLng b) => _distancia.as(LengthUnit.Kilometer, a, b);

  static Duration _minutos(double m) => Duration(milliseconds: (m * 60000).round());
}
