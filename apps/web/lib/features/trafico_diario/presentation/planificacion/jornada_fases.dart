import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:latlong2/latlong.dart';

/// Hito real de un traslado marcado desde la app móvil (hora y, si hay, posición)
class HitoTraslado {
  const HitoTraslado(this.etiqueta, this.hora, this.posicion);

  final String etiqueta;
  final DateTime? hora;
  final LatLng? posicion;
}

/// Lectura de las fases reales de un traslado (sin interfaz).
/// La comparten el informe PDF, la lista y el mapa grande de la jornada.
abstract final class JornadaFases {
  static List<HitoTraslado> hitos(TrasladoEntity t) => <HitoTraslado>[
    HitoTraslado('Recibido', t.fechaRecibidoConductor?.toLocal(), null),
    HitoTraslado('En origen', t.fechaEnOrigen?.toLocal(), punto(t.ubicacionEnOrigen)),
    HitoTraslado('Sale de origen', t.fechaSaliendoOrigen?.toLocal(), punto(t.ubicacionSaliendoOrigen)),
    HitoTraslado('En destino', t.fechaEnDestino?.toLocal(), punto(t.ubicacionEnDestino)),
    HitoTraslado('Finalizado', t.fechaFinalizado?.toLocal(), punto(t.ubicacionFinalizado)),
  ];

  /// Posición guardada por la app (`{lat, lng, ...}`)
  static LatLng? punto(Map<String, dynamic>? u) {
    final num? lat = u?['lat'] as num?;
    final num? lng = u?['lng'] as num?;
    return lat == null || lng == null ? null : LatLng(lat.toDouble(), lng.toDouble());
  }

  /// Minutos entre la llegada al origen y la hora programada (+ tarde, − antes)
  static int? desfaseRecogida(TrasladoEntity t) {
    final DateTime? llegada = t.fechaEnOrigen;
    final DateTime? hora = t.horaProgramada;
    return llegada == null || hora == null ? null : llegada.difference(hora).inMinutes;
  }

  /// "en hora", "7 min tarde", "56 min antes" ('' si aún no ha llegado)
  static String textoDesfase(TrasladoEntity t) => switch (desfaseRecogida(t)) {
    null => '',
    0 => 'en hora',
    final int m when m > 0 => '$m min tarde',
    final int m => '${-m} min antes',
  };

  /// Duración real en minutos (la guardada o desde la llegada al origen hasta el fin)
  static int? duracionReal(TrasladoEntity t) {
    final int? guardada = t.duracionRealMinutos;
    if (guardada != null && guardada > 0) {
      return guardada;
    }
    final DateTime? a = t.fechaEnOrigen ?? t.fechaRecibidoConductor;
    final DateTime? b = t.fechaFinalizado ?? t.fechaEnDestino;
    return a == null || b == null || !b.isAfter(a) ? null : b.difference(a).inMinutes;
  }
}
