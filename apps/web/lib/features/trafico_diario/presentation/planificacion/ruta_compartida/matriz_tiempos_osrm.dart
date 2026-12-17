import 'dart:convert';
import 'dart:math' as math;

import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/ruta_compartida_modelos.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Matriz de tiempos por carretera con OSRM (`/table`): una sola petición para
/// todos los puntos.
///
/// [host] es el servidor público de pruebas; para producción, un OSRM propio
/// (ver docs/plans/ruta_compartida_conductor.md).
class MatrizTiemposOsrm implements ProveedorMatrizTiempos {
  MatrizTiemposOsrm({http.Client? client, this.host = 'router.project-osrm.org'})
    : _client = client ?? http.Client();

  final http.Client _client;
  final String host;

  /// Velocidad media para los tramos que OSRM no sabe resolver (km/h)
  static const double _kmhRespaldo = 50;

  /// Rodeo medio de la carretera frente a la línea recta
  static const double _factorCarretera = 1.3;

  @override
  Future<MatrizTiempos> matriz(List<PuntoRuta> puntos) async {
    if (puntos.length < 2) {
      return MatrizTiempos(<List<double>>[
        for (int i = 0; i < puntos.length; i++) <double>[0],
      ]);
    }
    final String coordenadas = puntos.map((PuntoRuta p) => '${p.longitud},${p.latitud}').join(';');
    final Uri uri = Uri.https(host, '/table/v1/driving/$coordenadas', <String, String>{'annotations': 'duration'});
    debugPrint('🗺️ Matriz OSRM: ${puntos.length} puntos');
    final http.Response res = await _client.get(uri, headers: const <String, String>{'Accept': 'application/json'});
    if (res.statusCode != 200) {
      throw Exception('OSRM /table respondió ${res.statusCode}');
    }
    final Map<String, dynamic> json = jsonDecode(res.body) as Map<String, dynamic>;
    if (json['code'] != 'Ok') {
      throw Exception('OSRM /table: ${json['code']} ${json['message'] ?? ''}');
    }
    final List<dynamic> filas = json['durations'] as List<dynamic>;
    return MatrizTiempos(<List<double>>[
      for (int i = 0; i < puntos.length; i++)
        <double>[
          for (int j = 0; j < puntos.length; j++)
            ((filas[i] as List<dynamic>)[j] as num?)?.toDouble() ?? segundosRespaldo(puntos[i], puntos[j]),
        ],
    ]);
  }

  /// Estimación sin carretera: línea recta × rodeo a velocidad media
  static double segundosRespaldo(PuntoRuta a, PuntoRuta b) {
    const double radioKm = 6371;
    double rad(double g) => g * math.pi / 180;
    final double dLat = rad(b.latitud - a.latitud);
    final double dLon = rad(b.longitud - a.longitud);
    final double h =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(a.latitud)) * math.cos(rad(b.latitud)) * math.pow(math.sin(dLon / 2), 2);
    final double km = 2 * radioKm * math.asin(math.sqrt(h)) * _factorCarretera;
    return km / _kmhRespaldo * 3600;
  }
}
