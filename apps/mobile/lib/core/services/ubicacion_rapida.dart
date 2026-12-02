import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Obtiene la ubicación sin bloquear al usuario
///
/// En garajes o sótanos de hospital el GPS puede tardar minutos. Estrategia:
/// 1. Última posición conocida si es reciente (< [_antiguedadMaxima]).
/// 2. Posición actual con límite de [_tiempoMaximo].
/// 3. Última posición conocida aunque sea antigua.
/// 4. `null` (el cambio de estado se registra igualmente, sin ubicación).
class UbicacionRapida {
  const UbicacionRapida._();

  static const Duration _antiguedadMaxima = Duration(minutes: 2);
  static const Duration _tiempoMaximo = Duration(seconds: 6);

  static Future<UbicacionEntity?> obtener() async {
    Position? ultima;
    try {
      ultima = await Geolocator.getLastKnownPosition();
      if (ultima != null && DateTime.now().difference(ultima.timestamp) < _antiguedadMaxima) {
        return _aEntidad(ultima);
      }
    } catch (e) {
      debugPrint('⚠️ [UbicacionRapida] Sin última posición: $e');
    }

    try {
      final Position actual = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: _tiempoMaximo,
        ),
      );
      return _aEntidad(actual);
    } catch (e) {
      debugPrint('⚠️ [UbicacionRapida] GPS no disponible a tiempo: $e');
    }

    return ultima != null ? _aEntidad(ultima) : null;
  }

  static UbicacionEntity _aEntidad(Position p) {
    return UbicacionEntity(
      latitud: p.latitude,
      longitud: p.longitude,
      precision: p.accuracy,
      timestamp: p.timestamp,
    );
  }
}
