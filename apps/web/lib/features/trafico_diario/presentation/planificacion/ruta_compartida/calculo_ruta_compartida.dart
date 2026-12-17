import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/services/routing_service.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/matriz_tiempos_osrm.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/optimizador_ruta_compartida.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/resolutor_puntos_ruta.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/ruta_compartida_modelos.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:latlong2/latlong.dart';

/// Ruta propuesta para revisar y aceptar
class PropuestaRutaCompartida {
  const PropuestaRutaCompartida({
    required this.ruta,
    required this.salida,
    required this.salidaGps,
    required this.traslados,
    required this.avisos,
    this.geometria,
    this.horaSalida,
    this.datos,
  });

  final RutaCompartida ruta;
  final PuntoRuta salida;

  /// true = última posición GPS del vehículo; false = primera recogida
  final bool salidaGps;

  /// Traslados incluidos, por id
  final Map<String, TrasladoEntity> traslados;

  /// Avisos del cálculo (sin ubicar, en curso, plazas…)
  final List<String> avisos;

  /// Trazado por carretera (null = no disponible, se unen las paradas en línea recta)
  final List<LatLng>? geometria;

  /// Hora a la que hay que salir para que todos lleguen a su cita
  final DateTime? horaSalida;

  /// Lo necesario para reordenar a mano sin volver a pedir tiempos (null = no se puede)
  final DatosCalculoRuta? datos;

  DateTime? horaDe(ParadaRuta p) => horaSalida?.add(Duration(seconds: p.llegadaSegundos.round()));

  /// Posiciones 1…n de cada traslado para guardar en BD
  List<OrdenRutaTrasladoEntity> get orden {
    final Map<String, int> recogida = <String, int>{};
    final Map<String, DateTime?> hora = <String, DateTime?>{};
    final List<OrdenRutaTrasladoEntity> res = <OrdenRutaTrasladoEntity>[];
    for (int i = 0; i < ruta.paradas.length; i++) {
      final ParadaRuta p = ruta.paradas[i];
      if (p.esRecogida) {
        recogida[p.pasajero.id] = i + 1;
        hora[p.pasajero.id] = horaDe(p);
      } else {
        res.add(OrdenRutaTrasladoEntity(
          trasladoId: p.pasajero.id,
          ordenRecogida: recogida[p.pasajero.id]!,
          ordenEntrega: i + 1,
          horaRecogida: hora[p.pasajero.id],
        ));
      }
    }
    return res;
  }
}

/// Datos de un cálculo que se reutilizan al reordenar a mano
class DatosCalculoRuta {
  const DatosCalculoRuta({
    required this.pasajeros,
    required this.matriz,
    required this.capacidad,
    required this.dia,
    required this.avisosBase,
    this.salidaMinima,
  });

  final List<PasajeroRuta> pasajeros;
  final MatrizTiempos matriz;
  final CapacidadVehiculo capacidad;
  final DateTime dia;

  /// Avisos que no dependen del orden (sin ubicar, en curso, sin GPS…)
  final List<String> avisosBase;
  final double? salidaMinima;
}

/// Calcula la ruta compartida de un conductor con sus traslados del día
class CalculoRutaCompartida {
  CalculoRutaCompartida({
    required ResolutorPuntosRuta resolutor,
    ProveedorMatrizTiempos? matriz,
    RoutingService? routing,
    this.optimizador = const OptimizadorRutaCompartida(),
  }) : _resolutor = resolutor,
       _matriz = matriz ?? MatrizTiemposOsrm(),
       _routing = routing;

  final ResolutorPuntosRuta _resolutor;
  final ProveedorMatrizTiempos _matriz;
  RoutingService? _routing;
  final OptimizadorRutaCompartida optimizador;

  RoutingService get _trazador => _routing ??= GetIt.instance<RoutingService>();

  /// Estados en los que el paciente aún no se ha recogido
  static const Set<String> _sinEmpezar = <String>{'pendiente', 'asignado', 'enviado', 'recibido_conductor'};

  static bool sinEmpezar(TrasladoEntity t) => t.fechaEnOrigen == null && _sinEmpezar.contains(t.estado ?? 'pendiente');

  Future<PropuestaRutaCompartida> calcular({
    required List<TrasladoEntity> traslados,
    required String Function(TrasladoEntity) nombre,
    required CapacidadVehiculo capacidad,
    required DateTime dia,
    PuntoRuta? posicion,
  }) async {
    final List<String> avisos = <String>[
      for (final TrasladoEntity t in traslados)
        if (!sinEmpezar(t)) '${nombre(t)} ya está en curso o terminado: no se incluye',
    ];
    final PuntosResueltos r = await _resolutor.resolver(traslados.where(sinEmpezar).toList(), nombre: nombre);
    avisos.addAll(r.avisos);
    final List<PasajeroRuta> pasajeros = <PasajeroRuta>[
      for (final PuntosTraslado p in r.puntos)
        PasajeroRuta(
          id: p.traslado.id,
          nombre: nombre(p.traslado),
          recogida: p.recogida,
          destino: p.destino,
          camilla: p.traslado.requiereCamilla ?? false,
          plazasSentado: (p.traslado.requiereAcompanante ?? false) ? 2 : 1,
          citaSegundos: _segundosDelDia(p.traslado.horaCita),
          recogidaSegundos: _segundosDelDia(p.traslado.horaProgramada),
        ),
    ];
    final PuntoRuta? gps = posicion;
    final PuntoRuta inicio = gps ?? (pasajeros.isEmpty ? const PuntoRuta(latitud: 0, longitud: 0) : pasajeros.first.recogida);
    if (gps == null && pasajeros.isNotEmpty) {
      avisos.add('Sin posición GPS del vehículo: la ruta empieza en la primera recogida');
    }
    final MatrizTiempos leida = pasajeros.isEmpty
        ? const MatrizTiempos(<List<double>>[<double>[0]])
        : await _matriz.matriz(<PuntoRuta>[inicio, for (final PasajeroRuta p in pasajeros) ...<PuntoRuta>[p.recogida, p.destino]]);
    // Sin GPS la salida es libre: se empieza en la recogida que mejor convenga
    final MatrizTiempos m = gps != null ? leida : _salidaLibre(leida);
    // Desde el GPS de hoy no se puede salir antes de ahora
    final double? salidaMinima = gps != null && _esHoy(dia) ? _segundosDelDia(DateTime.now()) : null;
    final RutaCompartida ruta = optimizador.optimizar(
      pasajeros: pasajeros,
      matriz: m,
      capacidad: capacidad,
      salidaMinimaSegundos: salidaMinima,
    );
    return _propuesta(
      ruta: ruta,
      gps: gps,
      inicio: inicio,
      traslados: <String, TrasladoEntity>{for (final PuntosTraslado p in r.puntos) p.traslado.id: p.traslado},
      datos: DatosCalculoRuta(
        pasajeros: pasajeros,
        matriz: m,
        capacidad: capacidad,
        dia: dia,
        avisosBase: avisos,
        salidaMinima: salidaMinima,
      ),
    );
  }

  /// Recalcula horas y avisos con el orden puesto a mano (sin pedir tiempos otra vez).
  /// null si el orden no es válido (dejar a alguien antes de recogerlo).
  Future<PropuestaRutaCompartida?> reordenar(PropuestaRutaCompartida p, List<ParadaRuta> orden) async {
    final DatosCalculoRuta? d = p.datos;
    if (d == null) {
      return null;
    }
    final RutaCompartida? ruta = optimizador.conOrden(
      pasajeros: d.pasajeros,
      matriz: d.matriz,
      orden: <(String, bool)>[for (final ParadaRuta x in orden) (x.pasajero.id, x.esRecogida)],
      capacidad: d.capacidad,
      salidaMinimaSegundos: d.salidaMinima,
    );
    if (ruta == null) {
      return null;
    }
    return _propuesta(
      ruta: ruta,
      gps: p.salidaGps ? p.salida : null,
      inicio: p.salida,
      traslados: p.traslados,
      datos: d,
    );
  }

  Future<PropuestaRutaCompartida> _propuesta({
    required RutaCompartida ruta,
    required PuntoRuta? gps,
    required PuntoRuta inicio,
    required Map<String, TrasladoEntity> traslados,
    required DatosCalculoRuta datos,
  }) async {
    final PuntoRuta salida = gps ?? (ruta.paradas.isEmpty ? inicio : ruta.paradas.first.punto);
    final DateTime dia = datos.dia;
    return PropuestaRutaCompartida(
      ruta: ruta,
      salida: salida,
      salidaGps: gps != null,
      traslados: traslados,
      avisos: <String>[...datos.avisosBase, ...ruta.avisos],
      geometria: await _trazado(salida, ruta),
      horaSalida: ruta.salidaSegundos == null
          ? null
          : DateTime(dia.year, dia.month, dia.day).add(Duration(seconds: ruta.salidaSegundos!.round())),
      datos: datos,
    );
  }

  Future<List<LatLng>?> _trazado(PuntoRuta salida, RutaCompartida ruta) async {
    if (ruta.paradas.isEmpty) {
      return null;
    }
    RutaPunto rp(PuntoRuta p) => RutaPunto(latitud: p.latitud, longitud: p.longitud, nombre: p.nombre);
    final List<ParadaRuta> ps = ruta.paradas;
    try {
      final RutaCalculada c = await _trazador.calcularRutaConWaypoints(
        origen: rp(salida),
        waypoints: <RutaPunto>[for (final ParadaRuta p in ps.sublist(0, ps.length - 1)) rp(p.punto)],
        destino: rp(ps.last.punto),
      );
      return c.geometria;
    } catch (e) {
      debugPrint('🧭 Ruta: sin trazado por carretera: $e');
      return null;
    }
  }

  static MatrizTiempos _salidaLibre(MatrizTiempos m) => MatrizTiempos(<List<double>>[
    List<double>.filled(m.tamano, 0),
    ...m.segundos.skip(1),
  ]);

  static bool _esHoy(DateTime d) {
    final DateTime h = DateTime.now();
    return d.year == h.year && d.month == h.month && d.day == h.day;
  }

  /// Hora del día en segundos desde las 00:00 (hora local)
  static double? _segundosDelDia(DateTime? h) {
    final DateTime? l = h?.toLocal();
    return l == null ? null : (l.hour * 3600 + l.minute * 60 + l.second).toDouble();
  }
}
