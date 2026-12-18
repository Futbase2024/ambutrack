import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

/// Trazado por carretera entre varios puntos con OSRM público (el mismo que la web)
///
/// Solo dibuja la línea del mapa: si falla (sin cobertura, servicio caído) se
/// devuelve `null` y el mapa une los puntos en línea recta.
class OsrmTrazadoService {
  OsrmTrazadoService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const String _host = 'router.project-osrm.org';
  static const Duration _limite = Duration(seconds: 10);

  /// Recorrido que pasa por [puntos] en ese orden (mínimo 2)
  Future<List<LatLng>?> trazado(List<LatLng> puntos) async {
    if (puntos.length < 2) return null;
    final String coordenadas = puntos.map((LatLng p) => '${p.longitude},${p.latitude}').join(';');
    final Uri uri = Uri.https(_host, '/route/v1/driving/$coordenadas', <String, String>{
      'overview': 'full',
      'geometries': 'geojson',
    });
    try {
      final http.Response r = await _client.get(uri).timeout(_limite);
      if (r.statusCode != 200) {
        debugPrint('🧭 OSRM: respuesta ${r.statusCode}');
        return null;
      }
      return leerGeometria(json.decode(r.body));
    } catch (e) {
      debugPrint('🧭 OSRM: no se pudo calcular el trazado: $e');
      return null;
    }
  }

  /// Extrae la línea de la respuesta de OSRM (`[lng, lat]` → [LatLng])
  @visibleForTesting
  static List<LatLng>? leerGeometria(Object? cuerpo) {
    if (cuerpo is! Map<String, dynamic> || cuerpo['code'] != 'Ok') return null;
    final Object? rutas = cuerpo['routes'];
    if (rutas is! List || rutas.isEmpty) return null;
    final Object? geometria = (rutas.first as Map<String, dynamic>)['geometry'];
    if (geometria is! Map<String, dynamic>) return null;
    final Object? coords = geometria['coordinates'];
    if (coords is! List) return null;
    return <LatLng>[
      for (final Object? c in coords)
        if (c is List && c.length >= 2) LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()),
    ];
  }
}
