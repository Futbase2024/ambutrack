import 'dart:async';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/services/geocoding_service.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificacion_analisis.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_mapa_partes.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_traslado_valores.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/servicios_table.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

/// Vista Mapa de la planificación: origen de cada traslado del día con el color de su estado.
///
/// - Las direcciones se geocodifican poco a poco (Nominatim, 1 por segundo) y se guardan en memoria.
/// - Al pulsar un marcador se ve su ficha y la línea hasta el destino.
/// - Mantener pulsado y arrastrar un marcador al panel de conductores lo asigna.
class PlanificarMapa extends StatefulWidget {
  const PlanificarMapa({
    required this.traslados,
    required this.analisis,
    required this.valores,
    required this.onDetalle,
    super.key,
  });

  final List<TrasladoEntity> traslados;
  final PlanificacionAnalisis analisis;
  final PlanificarTrasladoValores valores;
  final ValueChanged<TrasladoEntity> onDetalle;

  @override
  State<PlanificarMapa> createState() => _PlanificarMapaState();
}

class _PlanificarMapaState extends State<PlanificarMapa> {
  /// Coordenadas por texto de lugar (null = no encontrado). Se conserva entre días y vistas.
  static final Map<String, LatLng?> _cache = <String, LatLng?>{};
  static const LatLng _centroPorDefecto = LatLng(36.53, -6.19);

  final MapController _map = MapController();
  final GeocodingService _geo = getIt<GeocodingService>();
  FiltroMapa _filtro = FiltroMapa.pendientes;
  String? _seleccionado;
  int _version = 0;
  bool _encuadrado = false;

  @override
  void initState() {
    super.initState();
    unawaited(_ubicar());
  }

  @override
  void didUpdateWidget(PlanificarMapa old) {
    super.didUpdateWidget(old);
    if (!identical(old.traslados, widget.traslados)) {
      unawaited(_ubicar());
    }
  }

  @override
  void dispose() {
    _version++;
    _map.dispose();
    super.dispose();
  }

  List<TrasladoEntity> get _visibles => widget.traslados.where(_filtro.incluye).toList();

  String _lugar(TrasladoEntity t, {required bool origen}) => lugarTrasladoMapa(widget.valores, t, origen: origen);

  /// Geocodifica los orígenes (y destinos) que aún no están en caché, uno a uno
  Future<void> _ubicar() async {
    final int version = ++_version;
    final List<String> pendientes = <String>{
      for (final TrasladoEntity t in widget.traslados.where(FiltroMapa.todos.incluye)) ...<String>[
        _lugar(t, origen: true),
        _lugar(t, origen: false),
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
  Map<String, LatLng> get _puntos {
    final Map<String, LatLng> r = <String, LatLng>{};
    final Map<String, int> repetidos = <String, int>{};
    for (final TrasladoEntity t in _visibles) {
      final LatLng? p = _cache[_lugar(t, origen: true)];
      if (p == null) {
        continue;
      }
      final String k = '${p.latitude.toStringAsFixed(5)},${p.longitude.toStringAsFixed(5)}';
      final int n = repetidos.update(k, (int v) => v + 1, ifAbsent: () => 0);
      r[t.id] = n == 0 ? p : LatLng(p.latitude + 0.00025 * n, p.longitude + 0.00035 * n);
    }
    return r;
  }

  int get _sinUbicar => widget.traslados
      .where(FiltroMapa.todos.incluye)
      .where((TrasladoEntity t) {
        final String l = _lugar(t, origen: true);
        return _cache.containsKey(l) && _cache[l] == null;
      })
      .length;

  int get _ubicados => widget.traslados
      .where(FiltroMapa.todos.incluye)
      .where((TrasladoEntity t) => _cache[_lugar(t, origen: true)] != null)
      .length;

  TrasladoEntity? get _sel => widget.traslados.where((TrasladoEntity t) => t.id == _seleccionado).firstOrNull;

  @override
  Widget build(BuildContext context) {
    final Map<String, LatLng> puntos = _puntos;
    final TrasladoEntity? sel = _sel;
    final LatLng? destinoSel = sel == null ? null : _cache[_lugar(sel, origen: false)];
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
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.ambutrack.web',
                maxZoom: 19,
              ),
              if (sel != null && destinoSel != null && puntos[sel.id] != null)
                PolylineLayer<Object>(
                  polylines: <Polyline<Object>>[
                    Polyline<Object>(
                      points: <LatLng>[puntos[sel.id]!, destinoSel],
                      color: colorTrasladoMapa(sel, widget.analisis),
                      strokeWidth: 3,
                      pattern: StrokePattern.dashed(segments: const <double>[10, 6]),
                    ),
                  ],
                ),
              MarkerLayer(
                markers: <Marker>[
                  if (sel != null && destinoSel != null)
                    Marker(
                      point: destinoSel,
                      child: Icon(Icons.place, size: 30, color: colorTrasladoMapa(sel, widget.analisis)),
                    ),
                  for (final TrasladoEntity t in _visibles)
                    if (puntos[t.id] != null)
                      Marker(
                        point: puntos[t.id]!,
                        width: 52,
                        height: 26,
                        child: _MarcadorInteractivo(
                          traslado: t,
                          color: colorTrasladoMapa(t, widget.analisis),
                          seleccionado: t.id == _seleccionado,
                          onTap: () => setState(() => _seleccionado = t.id),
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
              ),
            ),
          ),
          if (sel != null)
            Positioned(
              left: 12,
              bottom: 12,
              child: FichaTrasladoMapa(
                traslado: sel,
                valores: widget.valores,
                color: colorTrasladoMapa(sel, widget.analisis),
                onDetalle: () => widget.onDetalle(sel),
                onCerrar: () => setState(() => _seleccionado = null),
              ),
            ),
          if (widget.traslados.isEmpty)
            const Center(
              child: Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No hay traslados este día', style: TextStyle(color: AppColors.gray600)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Marcador que se pulsa para ver la ficha y se arrastra (pulsación larga) al panel de conductores
class _MarcadorInteractivo extends StatelessWidget {
  const _MarcadorInteractivo({
    required this.traslado,
    required this.color,
    required this.seleccionado,
    required this.onTap,
  });

  final TrasladoEntity traslado;
  final Color color;
  final bool seleccionado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Widget marcador = MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: MarcadorTrasladoMapa(traslado: traslado, color: color, seleccionado: seleccionado),
      ),
    );
    final GrupoPlanificacion g = GrupoPlanificacion.of(traslado);
    if (g != GrupoPlanificacion.sinAsignar && g != GrupoPlanificacion.asignados) {
      return marcador;
    }
    return LongPressDraggable<TrasladosArrastrados>(
      data: TrasladosArrastrados(<String>[traslado.id]),
      feedback: Material(
        color: Colors.transparent,
        child: SizedBox(
          width: 52,
          height: 26,
          child: MarcadorTrasladoMapa(traslado: traslado, color: color, seleccionado: true),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.3, child: marcador),
      child: marcador,
    );
  }
}
