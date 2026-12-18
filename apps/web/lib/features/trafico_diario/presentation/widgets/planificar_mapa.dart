import 'dart:async';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/services/geocoding_service.dart';
import 'package:ambutrack_web/core/widgets/mapa/capa_teselas_osm.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/domicilios_guardados.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificacion_analisis.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recurso_turno.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/calculo_ruta_compartida.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_mapa_marcador.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_mapa_partes.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_traslado_valores.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/ruta_compartida/capa_rutas_guardadas.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/ruta_compartida/mapa_por_vehiculo.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/ruta_compartida/panel_ruta_mapa.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/ruta_compartida/ruta_compartida_apertura.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/ruta_compartida/ruta_manual_barra.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// Vista Mapa de la planificación: origen de cada traslado del día con el color de su estado.
///
/// - Las direcciones se geocodifican poco a poco (Nominatim, 1 por segundo) y se guardan en memoria.
/// - Al pulsar un marcador se ve su ficha y la línea hasta el destino.
/// - Mantener pulsado y arrastrar un marcador al panel de conductores lo asigna.
/// - "Crear ruta": se eligen hasta 4 traslados pulsándolos y se calcula el orden de paradas.
/// - "Sugerir rutas" propone grupos y "Rutas guardadas" dibuja las ya hechas.
/// - En Asignados / En curso cada vehículo tiene su color y se dibuja su recorrido.
class PlanificarMapa extends StatefulWidget {
  const PlanificarMapa({
    required this.traslados,
    required this.analisis,
    required this.valores,
    required this.coordenadasCentros,
    required this.onDetalle,
    required this.recursos,
    required this.dia,
    this.controles,
    this.soloMarcados = false,
    this.onAsignar,
    super.key,
  });

  final List<TrasladoEntity> traslados;
  final PlanificacionAnalisis analisis;
  final PlanificarTrasladoValores valores;

  /// Coordenadas guardadas de los centros (por id o nombre): se usan antes que el buscador
  final Map<String, LatLng> coordenadasCentros;
  final ValueChanged<TrasladoEntity> onDetalle;

  /// Vehículos en turno: plazas del vehículo si todos los de la ruta son del mismo conductor
  final List<RecursoTurno> recursos;
  final DateTime dia;

  /// Botones de vista (ampliar, otra ventana) en la esquina superior derecha
  final Widget? controles;

  /// [traslados] son solo los marcados en la tabla: "Crear ruta" empieza con ellos
  final bool soloMarcados;

  /// Asignar traslados a un vehículo (al aplicar una ruta con vehículo elegido)
  final AsignarRuta? onAsignar;

  @override
  State<PlanificarMapa> createState() => _PlanificarMapaState();
}

class _PlanificarMapaState extends State<PlanificarMapa> {
  /// Coordenadas por texto de lugar (null = no encontrado). Se conserva entre días y vistas.
  static final Map<String, LatLng?> _cache = <String, LatLng?>{};
  static const LatLng _centroPorDefecto = LatLng(36.53, -6.19);

  final MapController _map = MapController();

  final GeocodingService _geo = getIt<GeocodingService>();
  final DomiciliosGuardados _domicilios = DomiciliosGuardados();
  FiltroMapa _filtro = FiltroMapa.sinAsignar;
  String? _seleccionado;
  int _version = 0;
  bool _encuadrado = false;

  final SeleccionRutaManual _ruta = SeleccionRutaManual();
  bool _verGuardadas = false;

  @override
  void initState() {
    super.initState();
    unawaited(_ubicar());
  }

  @override
  void didUpdateWidget(PlanificarMapa old) {
    super.didUpdateWidget(old);
    // Solo si cambian los traslados (filtros o día), no en cada reconstrucción de la página
    if (!listEquals(_ids(old.traslados), _ids(widget.traslados))) {
      _ruta.conservar(_ids(widget.traslados).toSet());
      unawaited(_ubicar());
    }
  }

  @override
  void dispose() {
    _version++;
    _map.dispose();
    super.dispose();
  }

  /// En modo ruta, pulsar un traslado sin empezar lo añade o lo quita; si no, abre su ficha
  void _pulsar(TrasladoEntity t) => setState(() {
    final bool elegible = _ruta.activa && CalculoRutaCompartida.sinEmpezar(t);
    _seleccionado = elegible ? null : t.id;
    if (elegible) {
      _ruta.alternar(t.id);
    }
  });

  void _calcularRuta() => RutaCompartidaApertura.abrirSeleccion(
    context,
    traslados: _ruta.elegidos(widget.traslados),
    recursos: widget.recursos,
    dia: widget.dia,
    nombre: widget.valores.paciente,
    lugar: _lugar,
    onAsignar: widget.onAsignar,
  );

  static List<String> _ids(List<TrasladoEntity> l) => l.map((TrasladoEntity t) => t.id).toList();

  List<TrasladoEntity> get _visibles => widget.traslados.where(_filtro.incluye).toList();

  String _lugar(TrasladoEntity t, {required bool origen}) => lugarTrasladoMapa(widget.valores, t, origen: origen);

  /// Coordenadas guardadas del centro de ese extremo (null si es domicilio o no tiene)
  LatLng? _centro(TrasladoEntity t, {required bool origen}) {
    if ((origen ? t.tipoOrigen : t.tipoDestino) != 'centro_hospitalario') {
      return null;
    }
    final String valor = ((origen ? t.origen : t.destino) ?? '').trim();
    return widget.coordenadasCentros[valor] ?? widget.coordenadasCentros[valor.toUpperCase()];
  }

  /// Punto guardado en BD: el del centro o el del domicilio del paciente
  LatLng? _guardado(TrasladoEntity t, {required bool origen}) =>
      _centro(t, origen: origen) ?? _domicilios.de(t, origen: origen);

  /// Posición de un extremo: la guardada; si no hay, la encontrada por el buscador
  LatLng? _punto(TrasladoEntity t, {required bool origen}) =>
      _guardado(t, origen: origen) ?? _cache[_lugar(t, origen: origen)];

  /// ¿Está pendiente de buscar o ya se sabe que no se encuentra? (los centros con coordenadas no se buscan)
  bool _sinUbicarExtremo(TrasladoEntity t) {
    if (_guardado(t, origen: true) != null) {
      return false;
    }
    final String l = _lugar(t, origen: true);
    return _cache.containsKey(l) && _cache[l] == null;
  }

  /// Geocodifica los orígenes (y destinos) que aún no están en caché, uno a uno
  Future<void> _ubicar() async {
    final int version = ++_version;
    if (await _domicilios.cargar(widget.traslados)) {
      if (!mounted || version != _version) {
        return;
      }
      setState(() {});
      _encuadrado = false;
      _encuadrar();
    }
    final List<String> pendientes = <String>{
      for (final TrasladoEntity t in widget.traslados.where(FiltroMapa.todos.incluye)) ...<String>[
        if (_guardado(t, origen: true) == null) _lugar(t, origen: true),
        if (_guardado(t, origen: false) == null) _lugar(t, origen: false),
      ],
    }.where((String l) => l.trim().isNotEmpty && !_cache.containsKey(l)).toList();
    for (final String lugar in pendientes) {
      if (version != _version || !mounted) {
        return;
      }
      final Stopwatch reloj = Stopwatch()..start();
      try {
        final Map<String, double> c = await _geo.obtenerCoordenadas(query: lugar);
        _cache[lugar] = LatLng(c['lat']!, c['lng']!);
      } catch (e) {
        debugPrint('📍 PlanificarMapa: sin ubicar "$lugar": $e');
        _cache[lugar] = null;
      }
      if (!mounted || version != _version) {
        return;
      }
      setState(() {});
      _encuadrar();
      // Respeta el límite de Nominatim (1 petición por segundo) si la respuesta no vino de caché
      if (reloj.elapsedMilliseconds > 60) {
        await Future<void>.delayed(const Duration(milliseconds: 1100));
      }
    }
    _encuadrado = false;
    _encuadrar();
  }

  /// Encuadra todos los puntos visibles (una vez al empezar y otra al terminar de ubicar)
  void _encuadrar() {
    if (_encuadrado) {
      return;
    }
    final List<LatLng> puntos = _puntos.values.toList();
    if (puntos.isEmpty) {
      return;
    }
    _encuadrado = true;
    try {
      _map.fitCamera(
        puntos.length == 1
            ? CameraFit.coordinates(coordinates: puntos, maxZoom: 14, padding: const EdgeInsets.all(80))
            : CameraFit.bounds(bounds: LatLngBounds.fromPoints(puntos), padding: const EdgeInsets.all(60)),
      );
    } catch (e) {
      debugPrint('📍 PlanificarMapa: aún sin cámara ($e)');
      _encuadrado = false;
    }
  }

  /// Posición del origen de cada traslado visible; los que comparten lugar se separan un poco
  Map<String, LatLng> get _puntos => separarPuntosMapa(_visibles, _punto);

  int get _sinUbicar => widget.traslados
      .where(FiltroMapa.todos.incluye)
      .where(_sinUbicarExtremo)
      .length;

  int get _ubicados => widget.traslados
      .where(FiltroMapa.todos.incluye)
      .where((TrasladoEntity t) => _punto(t, origen: true) != null)
      .length;

  TrasladoEntity? get _sel => widget.traslados.where((TrasladoEntity t) => t.id == _seleccionado).firstOrNull;

  @override
  Widget build(BuildContext context) {
    final Map<String, LatLng> puntos = _puntos;
    final TrasladoEntity? sel = _sel;
    final LatLng? destinoSel = sel == null ? null : _punto(sel, origen: false);
    final bool porVehiculo = _filtro == FiltroMapa.asignados || _filtro == FiltroMapa.enCurso;
    final MapaPorVehiculo? vehiculos = porVehiculo ? MapaPorVehiculo(widget.traslados) : null;
    Color color(TrasladoEntity t) => vehiculos?.colorDe(t) ?? colorTrasladoMapa(t, widget.analisis);
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Stack(
        children: <Widget>[
          FlutterMap(
            mapController: _map,
            options: MapOptions(
              initialCenter: _centroPorDefecto,
              initialZoom: 10,
              onTap: (TapPosition _, LatLng _) => setState(() => _seleccionado = null),
            ),
            children: <Widget>[
              const CapaTeselasOsm(),
              if (vehiculos != null)
                CapaRutasGuardadas(rutas: vehiculos.rutas(_visibles, _punto))
              else if (_verGuardadas)
                CapaRutasGuardadas(rutas: RutaGuardadaMapa.desde(widget.traslados, _punto)),
              if (sel != null && destinoSel != null && puntos[sel.id] != null)
                CapaDestinoSeleccionado(
                  origen: puntos[sel.id]!,
                  destino: destinoSel,
                  color: color(sel),
                ),
              MarkerLayer(
                markers: <Marker>[
                  for (final TrasladoEntity t in _visibles)
                    if (puntos[t.id] != null)
                      Marker(
                        point: puntos[t.id]!,
                        width: 52,
                        height: 26,
                        child: MarcadorInteractivoMapa(
                          traslado: t,
                          color: color(t),
                          seleccionado: t.id == _seleccionado,
                          numeroRuta: _ruta.numero(t.id),
                          onTap: () => _pulsar(t),
                        ),
                      ),
                ],
              ),
            ],
          ),
          Positioned(
            top: 10,
            left: 10,
            right: 10,
            child: Align(
              alignment: Alignment.topLeft,
              child: BarraMapa(
                filtro: _filtro,
                onFiltro: (FiltroMapa f) => setState(() => _filtro = f),
                ubicados: _ubicados,
                total: widget.traslados.where(FiltroMapa.todos.incluye).length,
                sinUbicar: _sinUbicar,
                marcados: widget.soloMarcados ? widget.traslados.length : 0,
              ),
            ),
          ),
          if (vehiculos != null && _visibles.any((TrasladoEntity t) => t.idConductor != null))
            Positioned(
              top: 64,
              left: 10,
              child: LeyendaVehiculosMapa(vehiculos: vehiculos.leyenda(_visibles, widget.valores)),
            ),
          if (widget.controles != null) Positioned(top: 10, right: 10, child: widget.controles!),
          Positioned(
            right: 12,
            bottom: 12,
            child: PanelRutaMapa(
              ruta: _ruta,
              traslados: widget.traslados,
              nombre: widget.valores.paciente,
              punto: _punto,
              soloMarcados: widget.soloMarcados,
              verGuardadas: _verGuardadas,
              onCambio: setState,
              onCalcular: _calcularRuta,
              onVerGuardadas: () => setState(() => _verGuardadas = !_verGuardadas),
            ),
          ),
          if (sel != null)
            Positioned(
              left: 12,
              bottom: 12,
              child: FichaTrasladoMapa(
                traslado: sel,
                valores: widget.valores,
                color: color(sel),
                onDetalle: () => widget.onDetalle(sel),
                onCerrar: () => setState(() => _seleccionado = null),
              ),
            ),
          if (widget.traslados.isEmpty) const MapaSinTraslados(),
        ],
      ),
    );
  }
}
