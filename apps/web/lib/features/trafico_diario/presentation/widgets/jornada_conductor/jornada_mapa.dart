import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/models/traslado_con_ruta_info.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/jornada_conductor/jornada_format.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/jornada_conductor/jornada_mapa_marcadores.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

/// Mapa de la jornada: ruta planificada (numerada), recorrido GPS real del
/// día y posición actual del vehículo
class JornadaMapa extends StatelessWidget {
  const JornadaMapa({
    required this.ruta,
    required this.totalTraslados,
    required this.recorrido,
    required this.ultimaUbicacion,
    required this.onRecalcular,
    required this.onAmpliar,
    super.key,
  });

  /// Ruta calculada (null = aún calculando)
  final List<TrasladoConRutaInfo>? ruta;

  /// Traslados que se intentaron ubicar (para avisar de los que faltan)
  final int totalTraslados;
  final List<UbicacionVehiculoEntity> recorrido;
  final UbicacionVehiculoEntity? ultimaUbicacion;
  final VoidCallback onRecalcular;

  /// Abre la ficha grande de la ruta
  final VoidCallback onAmpliar;

  @override
  Widget build(BuildContext context) {
    final List<TrasladoConRutaInfo>? r = ruta;
    final double km = r == null
        ? 0
        : r.fold<double>(
            0,
            (double s, TrasladoConRutaInfo t) =>
                s + (t.distanciaTotalTrasladoKm ?? 0) + (t.distanciaDesdeAnteriorKm ?? 0),
          );
    final int min = r == null
        ? 0
        : r.fold<int>(
            0,
            (int s, TrasladoConRutaInfo t) =>
                s + (t.tiempoTotalTrasladoMinutos ?? 0) + (t.tiempoDesdeAnteriorMinutos ?? 0),
          );
    final int sinUbicar = r == null ? 0 : totalTraslados - r.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        JornadaSeccionTitulo(
          texto: 'Mapa de la ruta',
          icono: Icons.map_outlined,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              IconButton(
                tooltip: 'Recalcular ruta',
                visualDensity: VisualDensity.compact,
                onPressed: r == null ? null : onRecalcular,
                icon: const Icon(Icons.refresh, size: 16, color: AppColors.gray600),
              ),
              TextButton.icon(
                onPressed: r == null || r.isEmpty ? null : onAmpliar,
                icon: const Icon(Icons.open_in_full, size: 15),
                label: const Text('Ampliar'),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 240,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: r == null
                ? const _Calculando()
                : Stack(
                    children: <Widget>[
                      Positioned.fill(
                        child: _Mapa(ruta: r, recorrido: recorrido, ultimaUbicacion: ultimaUbicacion),
                      ),
                      if (r.isNotEmpty)
                        Positioned(
                          right: 8,
                          top: 8,
                          child: IconButton.filled(
                            tooltip: 'Ver la ruta en grande',
                            style: IconButton.styleFrom(backgroundColor: Colors.white),
                            onPressed: onAmpliar,
                            icon: const Icon(Icons.open_in_full, size: 18, color: AppColors.primary),
                          ),
                        ),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 6),
        if (r != null)
          Text(
            '📏 ${km.round()} km  ·  ⏱ ${JornadaFormat.duracion(Duration(minutes: min))} estimados en ruta'
            '${sinUbicar > 0 ? '  ·  $sinUbicar sin ubicar' : ''}',
            style: const TextStyle(fontSize: 11.5, color: AppColors.gray600),
          ),
        const SizedBox(height: 4),
        const LeyendaMapaJornada(),
      ],
    );
  }
}

class _Calculando extends StatelessWidget {
  const _Calculando();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: AppColors.gray50,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2)),
            SizedBox(height: 8),
            Text('Calculando ruta…', style: TextStyle(fontSize: 12, color: AppColors.gray500)),
          ],
        ),
      ),
    );
  }
}

class _Mapa extends StatelessWidget {
  const _Mapa({required this.ruta, required this.recorrido, required this.ultimaUbicacion});

  final List<TrasladoConRutaInfo> ruta;
  final List<UbicacionVehiculoEntity> recorrido;
  final UbicacionVehiculoEntity? ultimaUbicacion;

  static LatLng _p(PuntoUbicacion p) => LatLng(p.latitud, p.longitud);

  @override
  Widget build(BuildContext context) {
    final UbicacionVehiculoEntity? u = ultimaUbicacion;
    final List<LatLng> gps = <LatLng>[for (final UbicacionVehiculoEntity x in recorrido) LatLng(x.latitud, x.longitud)];
    final List<LatLng> todos = <LatLng>[
      for (final TrasladoConRutaInfo t in ruta) ...<LatLng>[_p(t.origen), _p(t.destino)],
      ...gps,
      if (u != null) LatLng(u.latitud, u.longitud),
    ];
    if (todos.isEmpty) {
      return const ColoredBox(
        color: AppColors.gray50,
        child: Center(
          child: Text('Sin ubicaciones para mostrar', style: TextStyle(fontSize: 12, color: AppColors.gray500)),
        ),
      );
    }
    return FlutterMap(
      options: MapOptions(
        initialCenter: todos.first,
        initialZoom: 12,
        initialCameraFit: todos.length > 1
            ? CameraFit.coordinates(coordinates: todos, padding: const EdgeInsets.all(28), maxZoom: 15)
            : null,
      ),
      children: <Widget>[
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.ambutrack.web',
          maxZoom: 19,
        ),
        PolylineLayer<Object>(
          polylines: <Polyline<Object>>[
            for (final TrasladoConRutaInfo t in ruta)
              Polyline<Object>(
                points: t.geometriaRuta ?? <LatLng>[_p(t.origen), _p(t.destino)],
                strokeWidth: 3.5,
                color: AppColors.primary,
              ),
            if (gps.length > 1) Polyline<Object>(points: gps, strokeWidth: 3, color: AppColors.secondary),
          ],
        ),
        MarkerLayer(
          markers: <Marker>[
            for (final TrasladoConRutaInfo t in ruta) ...<Marker>[
              Marker(point: _p(t.destino), width: 14, height: 14, child: const MarcadorDestino()),
              Marker(point: _p(t.origen), width: 24, height: 24, child: MarcadorOrigen(orden: t.orden)),
            ],
            if (u != null)
              Marker(
                point: LatLng(u.latitud, u.longitud),
                child: MarcadorVehiculo(hora: u.timestamp),
              ),
          ],
        ),
      ],
    );
  }
}
