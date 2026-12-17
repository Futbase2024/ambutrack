import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/services/geocoding_service.dart';
import 'package:ambutrack_web/core/services/routing_service.dart';
import 'package:ambutrack_web/core/services/ruta_service.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/models/traslado_con_ruta_info.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/domicilios_guardados.dart';
import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

/// Texto que se geocodifica para el origen o destino de un traslado
typedef LugarTraslado = String Function(TrasladoEntity traslado);

/// Convierte una lista de traslados (en orden) en una ruta con coordenadas,
/// geometría por carretera, distancias, tiempos y hora estimada de llegada.
///
/// Lo usan la página de rutas de técnicos (RutasBloc) y la jornada del
/// conductor de la planificación.
class CalculadorRutaTraslados {
  const CalculadorRutaTraslados({
    required RutaService rutaService,
    required GeocodingService geocodingService,
    required RoutingService routingService,
    DomiciliosGuardados? domicilios,
  }) : _domicilios = domicilios,
       _rutaService = rutaService,
       _geocodingService = geocodingService,
       _routingService = routingService;

  final RutaService _rutaService;
  final GeocodingService _geocodingService;
  final RoutingService _routingService;

  /// Punto guardado del domicilio (ficha del paciente), antes que el buscador
  final DomiciliosGuardados? _domicilios;

  static String _origenPorDefecto(TrasladoEntity t) => t.origen ?? 'Origen desconocido';

  static String _destinoPorDefecto(TrasladoEntity t) => t.destino ?? 'Destino desconocido';

  /// Calcula la ruta de [traslados] en el orden recibido.
  ///
  /// Con [descartarSinUbicar] los traslados cuyo origen o destino no se pueden
  /// geocodificar se quitan (en lugar de inventar coordenadas aproximadas).
  Future<List<TrasladoConRutaInfo>> calcular(
    List<TrasladoEntity> traslados, {
    LugarTraslado origen = _origenPorDefecto,
    LugarTraslado destino = _destinoPorDefecto,
    bool descartarSinUbicar = false,
  }) async {
    final List<TrasladoConRutaInfo> ruta = <TrasladoConRutaInfo>[];
    await _domicilios?.cargar(traslados);
    for (int i = 0; i < traslados.length; i++) {
      final TrasladoEntity t = traslados[i];
      final PuntoUbicacion? a = _guardado(t, origen(t), origen: true) ??
          await _punto(origen(t), t.tipoOrigen, aproximar: !descartarSinUbicar);
      final PuntoUbicacion? b = _guardado(t, destino(t), origen: false) ??
          await _punto(destino(t), t.tipoDestino, aproximar: !descartarSinUbicar);
      if (a == null || b == null) {
        debugPrint('📍 Ruta: traslado ${t.id} sin ubicar, se omite del mapa');
        continue;
      }
      ruta.add(await _tramo(orden: i + 1, traslado: t, origen: a, destino: b, anterior: ruta.lastOrNull));
    }
    return ruta;
  }

  Future<TrasladoConRutaInfo> _tramo({
    required int orden,
    required TrasladoEntity traslado,
    required PuntoUbicacion origen,
    required PuntoUbicacion destino,
    required TrasladoConRutaInfo? anterior,
  }) async {
    final List<LatLng>? geometria = await _geometria(origen, destino);
    double? distanciaDesdeAnterior;
    int? tiempoDesdeAnterior;
    if (anterior != null) {
      distanciaDesdeAnterior = _rutaService.calcularDistanciaEntrePuntos(punto1: anterior.destino, punto2: origen);
      tiempoDesdeAnterior = _rutaService.calcularTiempoEstimado(distanciaKm: distanciaDesdeAnterior);
    }
    final double distancia = _rutaService.calcularDistanciaEntrePuntos(punto1: origen, punto2: destino);
    final int tiempo = _rutaService.calcularTiempoEstimado(distanciaKm: distancia);

    DateTime? llegada;
    final DateTime? llegadaAnterior = anterior?.horaEstimadaLlegada;
    if (anterior == null) {
      llegada = traslado.horaProgramada?.add(Duration(minutes: tiempo));
    } else if (llegadaAnterior != null && tiempoDesdeAnterior != null) {
      llegada = llegadaAnterior.add(Duration(minutes: tiempoDesdeAnterior + tiempo));
    }

    return TrasladoConRutaInfo(
      orden: orden,
      traslado: traslado,
      origen: origen,
      destino: destino,
      distanciaDesdeAnteriorKm: distanciaDesdeAnterior,
      tiempoDesdeAnteriorMinutos: tiempoDesdeAnterior,
      horaEstimadaLlegada: llegada,
      distanciaTotalTrasladoKm: distancia,
      tiempoTotalTrasladoMinutos: tiempo,
      geometriaRuta: geometria,
    );
  }

  PuntoUbicacion? _guardado(TrasladoEntity t, String nombre, {required bool origen}) {
    final LatLng? p = _domicilios?.de(t, origen: origen);
    return p == null
        ? null
        : PuntoUbicacion(
            nombre: nombre,
            latitud: p.latitude,
            longitud: p.longitude,
            tipo: origen ? t.tipoOrigen : t.tipoDestino,
          );
  }

  /// Ruta real por carretera (null = se dibuja en línea recta)
  Future<List<LatLng>?> _geometria(PuntoUbicacion origen, PuntoUbicacion destino) async {
    try {
      final RutaCalculada ruta = await _routingService.calcularRuta(
        origen: RutaPunto(latitud: origen.latitud, longitud: origen.longitud, nombre: origen.nombre),
        destino: RutaPunto(latitud: destino.latitud, longitud: destino.longitud, nombre: destino.nombre),
      );
      return ruta.geometria;
    } catch (e) {
      debugPrint('⚠️ Ruta: no se pudo calcular por carretera ($e), se usa línea recta');
      return null;
    }
  }

  /// Coordenadas reales (Nominatim). Si falla: aproximadas o null según [aproximar]
  Future<PuntoUbicacion?> _punto(String nombre, String? tipo, {required bool aproximar}) async {
    try {
      final Map<String, double> c = await _geocodingService.obtenerCoordenadas(
        query: nombre,
        contexto: _contexto(nombre, tipo),
      );
      return PuntoUbicacion(nombre: nombre, latitud: c['lat']!, longitud: c['lng']!, tipo: tipo);
    } catch (e) {
      debugPrint('⚠️ Ruta: error geocodificando "$nombre": $e');
      return aproximar ? _aproximado(nombre, tipo) : null;
    }
  }

  static String? _contexto(String nombre, String? tipo) {
    final String n = nombre.toUpperCase();
    if (n.contains('BÁRBATE') || n.contains('BARBATE')) {
      return 'Bárbate';
    }
    return tipo == 'hospital' || tipo == 'centro salud' ? 'Cádiz' : null;
  }

  /// Coordenadas inventadas pero estables (mismo nombre → mismo punto)
  static PuntoUbicacion _aproximado(String nombre, String? tipo) {
    final int hash = nombre.hashCode.abs();
    return PuntoUbicacion(
      nombre: nombre,
      latitud: 40 + hash % 1000 / 1000 - 0.5,
      longitud: -3 + hash ~/ 1000 % 1000 / 1000 - 0.5,
      tipo: tipo,
    );
  }
}
