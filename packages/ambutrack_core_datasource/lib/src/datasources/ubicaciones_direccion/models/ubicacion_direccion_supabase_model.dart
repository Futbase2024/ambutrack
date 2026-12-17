import '../entities/ubicacion_direccion_entity.dart';

/// Lectura y escritura de las columnas de ubicación.
///
/// - Pacientes: `domicilio_latitud`, `domicilio_longitud`, `domicilio_geo_fuente`
/// - Centros: `coordenadas_gps` (`point` de Postgres, llega como "(lng,lat)"),
///   `coordenadas_geo_fuente`
class UbicacionDireccionSupabaseModel {
  const UbicacionDireccionSupabaseModel._();

  static const String columnasPaciente = 'domicilio_latitud, domicilio_longitud, domicilio_geo_fuente';
  static const String columnasCentro = 'coordenadas_gps, coordenadas_geo_fuente';

  static UbicacionDireccionEntity? desdePaciente(Map<String, dynamic> json) {
    final double? lat = (json['domicilio_latitud'] as num?)?.toDouble();
    final double? lng = (json['domicilio_longitud'] as num?)?.toDouble();
    if (lat == null || lng == null) {
      return null;
    }
    return UbicacionDireccionEntity(latitud: lat, longitud: lng, fuente: _fuente(json['domicilio_geo_fuente']));
  }

  static UbicacionDireccionEntity? desdeCentro(Map<String, dynamic> json) {
    final List<double>? xy = leerPunto(json['coordenadas_gps'] as String?);
    if (xy == null) {
      return null;
    }
    return UbicacionDireccionEntity(latitud: xy[1], longitud: xy[0], fuente: _fuente(json['coordenadas_geo_fuente']));
  }

  static Map<String, dynamic> aPaciente(UbicacionDireccionEntity? u) => <String, dynamic>{
    'domicilio_latitud': u?.latitud,
    'domicilio_longitud': u?.longitud,
    'domicilio_geo_fuente': u?.fuente.valor,
  };

  static Map<String, dynamic> aCentro(UbicacionDireccionEntity? u) => <String, dynamic>{
    'coordenadas_gps': u == null ? null : '(${u.longitud},${u.latitud})',
    'coordenadas_geo_fuente': u?.fuente.valor,
  };

  /// "(x,y)" → [x, y] (x = longitud, y = latitud)
  static List<double>? leerPunto(String? texto) {
    if (texto == null) {
      return null;
    }
    final List<String> partes = texto.replaceAll(RegExp(r'[()\s]'), '').split(',');
    if (partes.length != 2) {
      return null;
    }
    final double? x = double.tryParse(partes[0]);
    final double? y = double.tryParse(partes[1]);
    return x == null || y == null ? null : <double>[x, y];
  }

  /// Sin fuente guardada (puntos antiguos) se da por revisado
  static FuenteUbicacion _fuente(Object? valor) => FuenteUbicacion.desde(valor as String?) ?? FuenteUbicacion.manual;
}
