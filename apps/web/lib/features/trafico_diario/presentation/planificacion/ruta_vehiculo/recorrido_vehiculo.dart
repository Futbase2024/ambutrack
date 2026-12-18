import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/sugeridor_rutas.dart';
import 'package:latlong2/latlong.dart';

/// Parada del recorrido de un vehículo: recoger o dejar a un paciente
class ParadaRecorrido {
  const ParadaRecorrido({required this.traslado, required this.recoger, required this.punto});

  final TrasladoEntity traslado;
  final bool recoger;
  final LatLng punto;

  /// Hora planificada: recogida estimada (o programada) al recoger; cita al dejar (si la hay)
  DateTime? get hora => (recoger ? (traslado.rutaHoraEstimada ?? traslado.horaProgramada) : traslado.horaCita)
      ?.toLocal();
}

/// Recorrido del día de un conductor: rutas compartidas en su orden y el resto por hora
/// (recogida y luego destino de cada traslado)
class RecorridoVehiculo {
  const RecorridoVehiculo({required this.idConductor, required this.paradas});

  final String idConductor;
  final List<ParadaRecorrido> paradas;

  List<LatLng> get puntos => <LatLng>[for (final ParadaRecorrido p in paradas) p.punto];

  /// Vehículo de los traslados (el primero que lo tenga)
  String? get idVehiculo => paradas
      .map((ParadaRecorrido p) => p.traslado.idVehiculo)
      .firstWhere((String? v) => v != null, orElse: () => null);

  /// Recorrido de cada conductor con traslados ubicados en [traslados]
  static Map<String, RecorridoVehiculo> porConductor(List<TrasladoEntity> traslados, PuntoTraslado punto) {
    final Map<String, int> inicioRuta = <String, int>{};
    for (final TrasladoEntity t in traslados.where((TrasladoEntity t) => t.enRutaCompartida)) {
      final int m = _minuto(t);
      inicioRuta.update(t.idConductor ?? '', (int v) => m < v ? m : v, ifAbsent: () => m);
    }
    final Map<String, List<(int, int, ParadaRecorrido)>> paradas = <String, List<(int, int, ParadaRecorrido)>>{};
    for (final TrasladoEntity t in traslados) {
      final String? c = t.idConductor;
      final LatLng? o = punto(t, origen: true);
      final LatLng? d = punto(t, origen: false);
      if (c == null || o == null || d == null) {
        continue;
      }
      final ParadaRecorrido recoger = ParadaRecorrido(traslado: t, recoger: true, punto: o);
      final ParadaRecorrido dejar = ParadaRecorrido(traslado: t, recoger: false, punto: d);
      final List<(int, int, ParadaRecorrido)> lista = paradas.putIfAbsent(c, () => <(int, int, ParadaRecorrido)>[]);
      if (t.enRutaCompartida) {
        final int base = inicioRuta[c]!;
        lista.addAll(<(int, int, ParadaRecorrido)>[(base, t.rutaOrdenRecogida!, recoger), (base, t.rutaOrdenEntrega!, dejar)]);
      } else {
        lista.addAll(<(int, int, ParadaRecorrido)>[(_minuto(t), 0, recoger), (_minuto(t), 1, dejar)]);
      }
    }
    return <String, RecorridoVehiculo>{
      for (final MapEntry<String, List<(int, int, ParadaRecorrido)>> e in paradas.entries)
        e.key: RecorridoVehiculo(
          idConductor: e.key,
          paradas: (e.value..sort(_porHora)).map(((int, int, ParadaRecorrido) p) => p.$3).toList(),
        ),
    };
  }

  static int _porHora((int, int, ParadaRecorrido) a, (int, int, ParadaRecorrido) b) {
    final int c = a.$1.compareTo(b.$1);
    return c != 0 ? c : a.$2.compareTo(b.$2);
  }

  static int _minuto(TrasladoEntity t) {
    final DateTime? h = t.horaProgramada?.toLocal();
    return h == null ? 0 : h.hour * 60 + h.minute;
  }
}
