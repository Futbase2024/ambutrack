import 'dart:async';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/mapa/capa_teselas_osm.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificacion_analisis.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recurso_turno.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/calculo_ruta_compartida.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_vehiculo/recorrido_vehiculo.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ubicaciones_traslados_mapa.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_mapa_marcador.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_mapa_partes.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_traslado_valores.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/ruta_compartida/capa_rutas_guardadas.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/ruta_compartida/mapa_por_vehiculo.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/ruta_compartida/panel_ruta_mapa.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/ruta_compartida/ruta_compartida_apertura.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/ruta_compartida/ruta_manual_barra.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/ruta_vehiculo/capa_recorrido_vehiculo.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/ruta_vehiculo/panel_recorrido_vehiculo.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/ruta_vehiculo/reproduccion_recorrido.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// Vista Mapa de la planificación: origen de cada traslado del día con el color de su estado.
///
/// - Las posiciones las da [UbicacionesTrasladosMapa] (BD o buscador, poco a poco).
/// - Al pulsar un marcador se ve su ficha y la línea hasta el destino.
/// - Mantener pulsado y arrastrar un marcador al panel de conductores lo asigna.
/// - "Crear ruta": se eligen hasta 4 traslados pulsándolos y se calcula el orden de paradas.
/// - "Sugerir rutas" propone grupos y "Rutas guardadas" dibuja las ya hechas.
/// - En Asignados / En curso cada vehículo tiene su color y se dibuja su recorrido; al elegir
///   uno (leyenda o marcador) se ve su detalle por carretera y se puede animar (plan o GPS real).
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
  static const LatLng _centroPorDefecto = LatLng(36.53, -6.19);

  final MapController _map = MapController();

  late final UbicacionesTrasladosMapa _ubic = UbicacionesTrasladosMapa(
    valores: widget.valores,
    centros: widget.coordenadasCentros,
  );
  FiltroMapa _filtro = FiltroMapa.sinAsignar;
  String? _seleccionado;
  bool _encuadrado = false;

  final SeleccionRutaManual _ruta = SeleccionRutaManual();
  bool _verGuardadas = false;

  /// Vehículo elegido en Asignados / En curso (detalle y animación)
  ReproduccionRecorrido? _repro;

  @override
  void initState() {
    super.initState();
    unawaited(_ubicar());
  }

  @override
  void didUpdateWidget(PlanificarMapa old) {
    super.didUpdateWidget(old);
    _ubic
      ..valores = widget.valores
      ..centros = widget.coordenadasCentros;
    // Solo si cambian los traslados (filtros o día), no en cada reconstrucción de la página
    if (!listEquals(_ids(old.traslados), _ids(widget.traslados))) {
      _ruta.conservar(_ids(widget.traslados).toSet());
      _cerrarVehiculo();
      unawaited(_ubicar());
    }
  }

  @override
  void dispose() {
    _ubic.cancelar();
    _repro?.dispose();
    _map.dispose();
    super.dispose();
  }

  /// En modo ruta, pulsar un traslado sin empezar lo añade o lo quita; en la vista por
  /// vehículo elige su vehículo; si no, abre su ficha
  void _pulsar(TrasladoEntity t) {
    if (!_ruta.activa && _porVehiculo && t.idConductor != null) {
      return _elegirVehiculo(t.idConductor!);
    }
    setState(() {
      final bool elegible = _ruta.activa && CalculoRutaCompartida.sinEmpezar(t);
      _seleccionado = elegible ? null : t.id;
      if (elegible) {
        _ruta.alternar(t.id);
      }
    });
  }

  bool get _porVehiculo => _filtro == FiltroMapa.asignados || _filtro == FiltroMapa.enCurso;

  void _cerrarVehiculo() {
    _repro?.dispose();
    _repro = null;
  }

  /// Elige el vehículo del conductor [id] (o lo quita si ya lo estaba): recorrido y animación
  void _elegirVehiculo(String id) {
    final bool mismo = id == _repro?.recorrido.idConductor;
    _cerrarVehiculo();
    final RecorridoVehiculo? r = mismo ? null : RecorridoVehiculo.porConductor(_visibles, _punto)[id];
    if (r != null) {
      _repro = ReproduccionRecorrido(recorrido: r, dia: widget.dia)..addListener(() => setState(() {}));
      unawaited(_repro!.cargar());
      _seleccionado = null;
      encajarMapa(_map, r.puntos);
    }
    setState(() {});
  }

  void _calcularRuta() => RutaCompartidaApertura.abrirSeleccion(
    context,
    traslados: _ruta.elegidos(widget.traslados),
    recursos: widget.recursos,
    dia: widget.dia,
    nombre: widget.valores.paciente,
    lugar: _ubic.lugar,
    onAsignar: widget.onAsignar,
  );

  static List<String> _ids(List<TrasladoEntity> l) => l.map((TrasladoEntity t) => t.id).toList();

  List<TrasladoEntity> get _visibles => widget.traslados.where(_filtro.incluye).toList();

  LatLng? _punto(TrasladoEntity t, {required bool origen}) => _ubic.punto(t, origen: origen);

  /// Busca las posiciones que faltan y encuadra al cargar los domicilios y al terminar
  Future<void> _ubicar() => _ubic.ubicar(
    widget.traslados,
    vivo: () => mounted,
    onCambio: ({required bool reencuadrar}) {
      setState(() {});
      if (reencuadrar) {
        _encuadrado = false;
      }
      _encuadrar();
    },
  );

  /// Encuadra todos los puntos visibles (una vez al empezar y otra al terminar de ubicar)
  void _encuadrar() {
    if (_encuadrado) {
      return;
    }
    _encuadrado = encajarMapa(_map, _puntos.values.toList());
  }

  /// Posición del origen de cada traslado visible; los que comparten lugar se separan un poco
  Map<String, LatLng> get _puntos => separarPuntosMapa(_visibles, _punto);

  int get _sinUbicar => widget.traslados.where(FiltroMapa.todos.incluye).where(_ubic.sinUbicar).length;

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
    final MapaPorVehiculo? vehiculos = _porVehiculo ? MapaPorVehiculo(widget.traslados) : null;
    final ReproduccionRecorrido? repro = _repro;
    final String? elegido = repro?.recorrido.idConductor;
    final Color colorElegido = vehiculos?.colores[elegido] ?? AppColors.primary;
    // Con un vehículo elegido, el resto se atenúa
    Color color(TrasladoEntity t) {
      final Color c = vehiculos?.colorDe(t) ?? colorTrasladoMapa(t, widget.analisis);
      return elegido == null || t.idConductor == elegido ? c : c.withValues(alpha: 0.35);
    }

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
                CapaRutasGuardadas(rutas: vehiculos.rutas(_visibles, _punto, seleccionado: elegido))
              else if (_verGuardadas)
                CapaRutasGuardadas(rutas: RutaGuardadaMapa.desde(widget.traslados, _punto)),
              if (sel != null && destinoSel != null && puntos[sel.id] != null)
                CapaDestinoSeleccionado(origen: puntos[sel.id]!, destino: destinoSel, color: color(sel)),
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
              if (repro != null) CapaRecorridoVehiculo(repro: repro, color: colorElegido),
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
                onFiltro: (FiltroMapa f) => setState(() {
                  _filtro = f;
                  _cerrarVehiculo();
                }),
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
              child: LeyendaVehiculosMapa(
                vehiculos: vehiculos.leyenda(_visibles, widget.valores),
                seleccionado: elegido,
                onElegir: _elegirVehiculo,
              ),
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
          if (repro != null)
            Positioned(
              left: 12,
              bottom: 12,
              child: PanelRecorridoVehiculo(
                repro: repro,
                color: colorElegido,
                titulo: MapaPorVehiculo.textoVehiculo(repro.recorrido.paradas.first.traslado, widget.valores),
                nombre: widget.valores.paciente,
                lugar: _ubic.lugar,
                onParada: (int i) =>
                    _map.move(repro.recorrido.paradas[i].punto, _map.camera.zoom < 13 ? 13 : _map.camera.zoom),
                onDetalle: widget.onDetalle,
                onCerrar: () => setState(_cerrarVehiculo),
              ),
            )
          else if (sel != null)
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
