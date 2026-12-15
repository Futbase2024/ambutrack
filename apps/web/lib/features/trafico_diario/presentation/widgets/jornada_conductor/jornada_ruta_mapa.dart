import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/models/traslado_con_ruta_info.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/jornada_fases.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/jornada_conductor/jornada_format.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/jornada_conductor/jornada_mapa_marcadores.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

/// Mapa grande de la ruta: tramos (el seleccionado resaltado), desplazamientos
/// entre servicios, recorrido GPS real, puntos marcados en la app y vehículo.
class JornadaRutaMapa extends StatelessWidget {
  const JornadaRutaMapa({
    required this.ruta,
    required this.recorrido,
    required this.ultimaUbicacion,
    required this.seleccionado,
    required this.controller,
    required this.onSeleccionar,
    super.key,
  });

  final List<TrasladoConRutaInfo> ruta;
  final List<UbicacionVehiculoEntity> recorrido;
  final UbicacionVehiculoEntity? ultimaUbicacion;

  /// Orden del tramo resaltado (null = todos igual)
  final int? seleccionado;
  final MapController controller;
  final ValueChanged<int> onSeleccionar;

  /// Línea discontinua (no puede ser const: el constructor valida los segmentos)
  static final StrokePattern _discontinua = StrokePattern.dashed(segments: const <double>[8, 6]);

  static LatLng _p(PuntoUbicacion p) => LatLng(p.latitud, p.longitud);

  /// Todos los puntos a encuadrar
  static List<LatLng> puntos(List<TrasladoConRutaInfo> ruta, List<UbicacionVehiculoEntity> gps) => <LatLng>[
    for (final TrasladoConRutaInfo t in ruta) ...<LatLng>[_p(t.origen), _p(t.destino)],
    for (final UbicacionVehiculoEntity u in gps) LatLng(u.latitud, u.longitud),
  ];

  /// Puntos de un tramo (para centrar el mapa al seleccionarlo)
  static List<LatLng> puntosTramo(TrasladoConRutaInfo t) =>
      t.geometriaRuta ?? <LatLng>[_p(t.origen), _p(t.destino)];

  bool _activo(TrasladoConRutaInfo t) => seleccionado == null || seleccionado == t.orden;

  @override
  Widget build(BuildContext context) {
    final List<LatLng> todos = puntos(ruta, recorrido);
    if (todos.isEmpty) {
      return const ColoredBox(
        color: AppColors.gray50,
        child: Center(child: Text('Sin ubicaciones para mostrar', style: TextStyle(color: AppColors.gray500))),
      );
    }
    final UbicacionVehiculoEntity? u = ultimaUbicacion;
    return FlutterMap(
      mapController: controller,
      options: MapOptions(
        initialCenter: todos.first,
        initialZoom: 11,
        initialCameraFit: todos.length > 1
            ? CameraFit.coordinates(coordinates: todos, padding: const EdgeInsets.all(48), maxZoom: 15)
            : null,
      ),
      children: <Widget>[
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.ambutrack.web',
          maxZoom: 19,
        ),
        PolylineLayer<Object>(polylines: _lineas()),
        MarkerLayer(
          markers: <Marker>[
            ..._hitos(),
            for (final TrasladoConRutaInfo t in ruta) ...<Marker>[
              Marker(
                point: _p(t.destino),
                width: 16,
                height: 16,
                child: MarcadorDestino(color: _activo(t) ? AppColors.primary : AppColors.gray400),
              ),
              Marker(
                point: _p(t.origen),
                width: seleccionado == t.orden ? 32 : 26,
                height: seleccionado == t.orden ? 32 : 26,
                child: GestureDetector(
                  onTap: () => onSeleccionar(t.orden),
                  child: Tooltip(
                    message: '${t.orden} · ${JornadaFormat.hhmm(t.traslado.horaProgramada)} · ${t.origen.nombre}',
                    child: MarcadorOrigen(
                      orden: t.orden,
                      color: _activo(t) ? AppColors.primary : AppColors.gray400,
                    ),
                  ),
                ),
              ),
            ],
            if (u != null) Marker(point: LatLng(u.latitud, u.longitud), child: MarcadorVehiculo(hora: u.timestamp)),
          ],
        ),
      ],
    );
  }

  List<Polyline<Object>> _lineas() {
    final List<LatLng> gps = <LatLng>[for (final UbicacionVehiculoEntity x in recorrido) LatLng(x.latitud, x.longitud)];
    return <Polyline<Object>>[
      // Desplazamiento en vacío entre el destino de un servicio y el origen del siguiente
      for (int i = 1; i < ruta.length; i++)
        Polyline<Object>(
          points: <LatLng>[_p(ruta[i - 1].destino), _p(ruta[i].origen)],
          strokeWidth: 2,
          color: AppColors.gray400,
          pattern: _discontinua,
        ),
      if (gps.length > 1) Polyline<Object>(points: gps, strokeWidth: 3, color: AppColors.secondary),
      // El seleccionado al final para que quede encima
      for (final TrasladoConRutaInfo t in <TrasladoConRutaInfo>[
        ...ruta.where((TrasladoConRutaInfo t) => t.orden != seleccionado),
        ...ruta.where((TrasladoConRutaInfo t) => t.orden == seleccionado),
      ])
        Polyline<Object>(
          points: puntosTramo(t),
          strokeWidth: seleccionado == t.orden ? 6 : 4,
          color: _activo(t) ? AppColors.primary : AppColors.primary.withValues(alpha: 0.3),
          borderColor: Colors.white,
          borderStrokeWidth: 1,
        ),
    ];
  }

  /// Puntos reales donde el conductor marcó "en origen", "finalizado"…
  List<Marker> _hitos() => <Marker>[
    for (final TrasladoConRutaInfo t in ruta)
      if (_activo(t))
        for (final HitoTraslado h in JornadaFases.hitos(t.traslado))
          if (h.posicion != null)
            Marker(
              point: h.posicion!,
              width: 11,
              height: 11,
              child: MarcadorHito(texto: '${t.orden} · ${h.etiqueta} ${JornadaFormat.hhmm(h.hora)}'),
            ),
  ];
}
