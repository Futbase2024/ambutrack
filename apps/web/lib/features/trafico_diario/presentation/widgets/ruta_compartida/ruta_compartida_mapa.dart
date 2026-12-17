import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/mapa/capa_teselas_osm.dart';
import 'package:ambutrack_web/core/widgets/ubicacion/ubicacion_mapa_partes.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/calculo_ruta_compartida.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/ruta_compartida_modelos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// Mapa de la ruta compartida: salida, paradas numeradas y trazado
class RutaCompartidaMapa extends StatelessWidget {
  const RutaCompartidaMapa({required this.propuesta, super.key});

  final PropuestaRutaCompartida propuesta;

  static LatLng _ll(PuntoRuta p) => LatLng(p.latitud, p.longitud);

  @override
  Widget build(BuildContext context) {
    final List<ParadaRuta> paradas = propuesta.ruta.paradas;
    final LatLng salida = _ll(propuesta.salida);
    final List<LatLng> linea =
        propuesta.geometria ?? <LatLng>[salida, for (final ParadaRuta p in paradas) _ll(p.punto)];
    final List<LatLng> todos = <LatLng>[salida, for (final ParadaRuta p in paradas) _ll(p.punto)];
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: FlutterMap(
        options: MapOptions(
          initialCenter: salida,
          initialZoom: 11,
          initialCameraFit: todos.length > 1
              ? CameraFit.coordinates(coordinates: todos, padding: const EdgeInsets.all(40))
              : null,
        ),
        children: <Widget>[
          const CapaTeselasOsm(),
          PolylineLayer<Object>(
            polylines: <Polyline<Object>>[
              Polyline<Object>(points: linea, strokeWidth: 4, color: AppColors.primary),
            ],
          ),
          MarkerLayer(
            markers: <Marker>[
              Marker(
                point: salida,
                child: const _Pin(color: AppColors.gray800, child: Icon(Icons.local_shipping, size: 15, color: Colors.white)),
              ),
              for (int i = 0; i < paradas.length; i++)
                Marker(
                  point: _ll(paradas[i].punto),
                  child: _Pin(
                    color: paradas[i].esRecogida ? AppColors.primary : AppColors.success,
                    child: Text(
                      '${i + 1}',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                  ),
                ),
            ],
          ),
          const UbicacionAtribucion(),
        ],
      ),
    );
  }
}

class _Pin extends StatelessWidget {
  const _Pin({required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: <BoxShadow>[BoxShadow(color: AppColors.gray900.withValues(alpha: 0.3), blurRadius: 4)],
      ),
      child: child,
    );
  }
}
