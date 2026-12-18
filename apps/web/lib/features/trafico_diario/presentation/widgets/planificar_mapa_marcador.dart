import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificacion_analisis.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/sugeridor_rutas.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_mapa_partes.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/servicios_table.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// Marcador que se pulsa para ver la ficha y se arrastra (pulsación larga) al panel de conductores.
///
/// En modo ruta, [numeroRuta] muestra la posición en la que se eligió el traslado.
class MarcadorInteractivoMapa extends StatelessWidget {
  const MarcadorInteractivoMapa({
    required this.traslado,
    required this.color,
    required this.seleccionado,
    required this.onTap,
    this.numeroRuta,
    super.key,
  });

  final TrasladoEntity traslado;
  final Color color;
  final bool seleccionado;
  final VoidCallback onTap;
  final int? numeroRuta;

  @override
  Widget build(BuildContext context) {
    final int? n = numeroRuta;
    final Widget marcador = MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Stack(
          clipBehavior: Clip.none,
          children: <Widget>[
            Positioned.fill(
              child: MarcadorTrasladoMapa(traslado: traslado, color: color, seleccionado: seleccionado || n != null),
            ),
            if (n != null) Positioned(top: -9, right: -9, child: _NumeroRuta(numero: n)),
          ],
        ),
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

class _NumeroRuta extends StatelessWidget {
  const _NumeroRuta({required this.numero});

  final int numero;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20,
      height: 20,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.primary,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: Text(
        '$numero',
        style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: Colors.white),
      ),
    );
  }
}

/// Aviso en el centro del mapa cuando no hay traslados que mostrar
class MapaSinTraslados extends StatelessWidget {
  const MapaSinTraslados({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text('No hay traslados este día', style: TextStyle(color: AppColors.gray600)),
        ),
      ),
    );
  }
}

/// Línea discontinua del traslado seleccionado hasta su destino, con el destino marcado
class CapaDestinoSeleccionado extends StatelessWidget {
  const CapaDestinoSeleccionado({required this.origen, required this.destino, required this.color, super.key});

  final LatLng origen;
  final LatLng destino;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        PolylineLayer<Object>(
          polylines: <Polyline<Object>>[
            Polyline<Object>(
              points: <LatLng>[origen, destino],
              color: color,
              strokeWidth: 3,
              pattern: StrokePattern.dashed(segments: const <double>[10, 6]),
            ),
          ],
        ),
        MarkerLayer(
          markers: <Marker>[Marker(point: destino, child: Icon(Icons.place, size: 30, color: color))],
        ),
      ],
    );
  }
}

/// Posición del origen de cada traslado; los que comparten lugar se separan un poco
Map<String, LatLng> separarPuntosMapa(List<TrasladoEntity> traslados, PuntoTraslado punto) {
  final Map<String, LatLng> r = <String, LatLng>{};
  final Map<String, int> repetidos = <String, int>{};
  for (final TrasladoEntity t in traslados) {
    final LatLng? p = punto(t, origen: true);
    if (p == null) {
      continue;
    }
    final String k = '${p.latitude.toStringAsFixed(5)},${p.longitude.toStringAsFixed(5)}';
    final int n = repetidos.update(k, (int v) => v + 1, ifAbsent: () => 0);
    r[t.id] = n == 0 ? p : LatLng(p.latitude + 0.00025 * n, p.longitude + 0.00035 * n);
  }
  return r;
}

/// Encuadra [puntos] en el mapa (false si aún no hay puntos o el mapa aún no tiene cámara)
bool encajarMapa(MapController map, List<LatLng> puntos) {
  if (puntos.isEmpty) {
    return false;
  }
  try {
    map.fitCamera(
      puntos.length == 1
          ? CameraFit.coordinates(coordinates: puntos, maxZoom: 14, padding: const EdgeInsets.all(80))
          : CameraFit.bounds(bounds: LatLngBounds.fromPoints(puntos), padding: const EdgeInsets.all(60)),
    );
    return true;
  } catch (e) {
    debugPrint('📍 Mapa: aún sin cámara ($e)');
    return false;
  }
}
