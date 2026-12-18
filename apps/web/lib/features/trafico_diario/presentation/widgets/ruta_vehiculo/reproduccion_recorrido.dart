import 'dart:async';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/services/routing_service.dart';
import 'package:ambutrack_web/features/geolocalizacion/domain/repositories/geolocalizacion_repository.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_vehiculo/linea_tiempo_recorrido.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_vehiculo/recorrido_vehiculo.dart';
import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

/// Qué se reproduce: lo planificado o lo que hizo el vehículo según su GPS
enum ModoReproduccion { planificado, gps }

/// Vehículo seleccionado en el mapa: trazado por carretera, GPS real del día y
/// reloj de la animación (play/pausa, velocidad y saltos).
class ReproduccionRecorrido extends ChangeNotifier {
  ReproduccionRecorrido({required this.recorrido, required this.dia});

  final RecorridoVehiculo recorrido;
  final DateTime dia;

  /// Trazado por carretera (vacío = aún no o sin servicio: se usan líneas rectas)
  List<LatLng> carretera = <LatLng>[];
  double? kmCarretera;
  double? _minutosCarretera;
  bool cargandoCarretera = true;

  List<UbicacionVehiculoEntity> gps = <UbicacionVehiculoEntity>[];
  bool cargandoGps = true;

  ModoReproduccion modo = ModoReproduccion.planificado;
  LineaTiempoRecorrido linea = const LineaTiempoRecorrido.vacia();
  late LineaTiempoRecorrido _planificada = _calcularPlanificada();
  DateTime? actual;
  bool reproduciendo = false;

  /// Minutos simulados por segundo real
  int velocidad = 5;
  static const List<int> velocidades = <int>[1, 5, 15];

  Timer? _timer;
  bool _cerrado = false;
  static const Duration _tick = Duration(milliseconds: 50);

  /// Pide el trazado por carretera y el GPS del día a la vez
  Future<void> cargar() async {
    _usarModo(ModoReproduccion.planificado);
    await Future.wait(<Future<void>>[_cargarCarretera(), _cargarGps()]);
  }

  Future<void> _cargarCarretera() async {
    final List<LatLng> p = recorrido.puntos;
    if (p.length >= 2) {
      try {
        final RutaCalculada r = await getIt<RoutingService>().calcularRutaConWaypoints(
          origen: _rp(p.first),
          waypoints: <RutaPunto>[for (final LatLng x in p.sublist(1, p.length - 1)) _rp(x)],
          destino: _rp(p.last),
        );
        carretera = r.geometria;
        kmCarretera = r.distanciaKm;
        _minutosCarretera = r.duracionMinutos;
      } catch (e) {
        debugPrint('🚑 ReproduccionRecorrido: sin trazado por carretera ($e)');
      }
    }
    cargandoCarretera = false;
    _planificada = _calcularPlanificada();
    if (modo == ModoReproduccion.planificado) {
      _usarModo(ModoReproduccion.planificado, conservarHora: true);
    }
    _avisar();
  }

  Future<void> _cargarGps() async {
    final String? vehiculo = recorrido.idVehiculo;
    if (vehiculo != null) {
      try {
        final DateTime desde = DateTime(dia.year, dia.month, dia.day);
        final DateTime hasta = desde.add(const Duration(days: 1));
        final List<UbicacionVehiculoEntity> r =
            await getIt<GeolocalizacionRepository>().getRecorrido(vehiculo, desde: desde);
        gps = r.where((UbicacionVehiculoEntity u) => u.timestamp.toLocal().isBefore(hasta)).toList();
      } catch (e) {
        debugPrint('🚑 ReproduccionRecorrido: sin GPS ($e)');
      }
    }
    cargandoGps = false;
    _avisar();
  }

  static RutaPunto _rp(LatLng p) => RutaPunto(latitud: p.latitude, longitud: p.longitude);

  LineaTiempoRecorrido _calcularPlanificada() {
    // Con trazado por carretera, la velocidad media sale de OSRM; en línea recta, ~36 km/h
    final double? km = kmCarretera;
    final double? min = _minutosCarretera;
    return LineaTiempoRecorrido.planificada(
      geometria: carretera,
      paradas: recorrido.paradas,
      dia: dia,
      kmPorMinuto: km != null && min != null && min > 0 && km > 0 ? km / min : 0.6,
    );
  }

  bool get hayGps => gps.length >= 2;

  /// Posición del vehículo a la hora actual
  LatLng? get posicion => actual == null ? null : linea.posicion(actual!);

  /// Parada alcanzada a la hora actual en lo planificado (-1 = ninguna)
  int get paradaActual => actual == null ? -1 : _planificada.paradaEn(actual!);

  /// Llegada planificada a cada parada
  List<DateTime> get llegadas => _planificada.llegadas;

  /// 0…1 de la reproducción
  double get progreso {
    if (linea.vacia || actual == null) {
      return 0;
    }
    final int total = linea.fin.difference(linea.inicio).inMilliseconds;
    return total <= 0 ? 0 : (actual!.difference(linea.inicio).inMilliseconds / total).clamp(0, 1);
  }

  void cambiarModo(ModoReproduccion m) {
    if (m == ModoReproduccion.gps && !hayGps) {
      return;
    }
    pausar();
    _usarModo(m);
    _avisar();
  }

  void _usarModo(ModoReproduccion m, {bool conservarHora = false}) {
    modo = m;
    linea = m == ModoReproduccion.gps ? LineaTiempoRecorrido.gps(gps) : _planificada;
    if (linea.vacia) {
      actual = null;
    } else if (!conservarHora || actual == null || actual!.isBefore(linea.inicio) || actual!.isAfter(linea.fin)) {
      actual = linea.inicio;
    }
  }

  void alternar() => reproduciendo ? pausar() : reproducir();

  void reproducir() {
    if (linea.vacia) {
      return;
    }
    if (actual == null || !actual!.isBefore(linea.fin)) {
      actual = linea.inicio;
    }
    reproduciendo = true;
    _timer?.cancel();
    _timer = Timer.periodic(_tick, (_) => _avanzar());
    _avisar();
  }

  void pausar() {
    _timer?.cancel();
    _timer = null;
    if (reproduciendo) {
      reproduciendo = false;
      _avisar();
    }
  }

  void _avanzar() {
    final int ms = (velocidad * 60 * _tick.inMilliseconds).round();
    final DateTime siguiente = actual!.add(Duration(milliseconds: ms));
    if (!siguiente.isBefore(linea.fin)) {
      actual = linea.fin;
      pausar();
    } else {
      actual = siguiente;
    }
    _avisar();
  }

  void cambiarVelocidad(int v) {
    velocidad = v;
    _avisar();
  }

  /// Salta a una fracción 0…1 de la reproducción
  void irA(double f) {
    if (linea.vacia) {
      return;
    }
    final int total = linea.fin.difference(linea.inicio).inMilliseconds;
    actual = linea.inicio.add(Duration(milliseconds: (total * f).round()));
    _avisar();
  }

  /// Salta a la hora de llegada a la parada [i] (en lo planificado)
  void irAParada(int i) {
    if (i < 0 || i >= llegadas.length) {
      return;
    }
    actual = llegadas[i];
    _avisar();
  }

  void _avisar() {
    if (!_cerrado) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _cerrado = true;
    _timer?.cancel();
    super.dispose();
  }
}
