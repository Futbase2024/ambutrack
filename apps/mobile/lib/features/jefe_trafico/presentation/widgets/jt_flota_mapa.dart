import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';
import '../../../../core/widgets/states/app_empty_state.dart';
import '../cubit/jt_flota_cubit.dart';

/// Mapa con la última posición de cada vehículo (verde: en servicio; gris: sin servicio o GPS antiguo)
class JtFlotaMapa extends StatelessWidget {
  const JtFlotaMapa({super.key, required this.vehiculos, required this.onTap});

  final List<JtVehiculoFlota> vehiculos;
  final ValueChanged<JtVehiculoFlota> onTap;

  @override
  Widget build(BuildContext context) {
    final List<JtVehiculoFlota> conPosicion = vehiculos.where((JtVehiculoFlota v) => v.ubicacion != null).toList();
    if (conPosicion.isEmpty) {
      return const AppEmptyState(
        icon: Icons.location_off_outlined,
        title: 'Sin posiciones',
        message: 'Ningún vehículo ha enviado su posición en los últimos 7 días.',
      );
    }
    final List<LatLng> puntos = conPosicion
        .map((JtVehiculoFlota v) => LatLng(v.ubicacion!.latitud, v.ubicacion!.longitud))
        .toList();
    return FlutterMap(
      options: MapOptions(
        initialCenter: puntos.first,
        initialZoom: 12,
        initialCameraFit: puntos.length > 1
            ? CameraFit.coordinates(coordinates: puntos, padding: const EdgeInsets.all(48), maxZoom: 15)
            : null,
      ),
      children: <Widget>[
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.emertrack.app',
          maxZoom: 19,
        ),
        MarkerLayer(
          markers: <Marker>[
            for (final JtVehiculoFlota v in conPosicion)
              Marker(
                point: LatLng(v.ubicacion!.latitud, v.ubicacion!.longitud),
                width: 120,
                height: 56,
                child: _Marcador(item: v, onTap: () => onTap(v)),
              ),
          ],
        ),
      ],
    );
  }
}

class _Marcador extends StatelessWidget {
  const _Marcador({required this.item, required this.onTap});

  final JtVehiculoFlota item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool activo = item.enCurso != null && item.gpsReciente;
    final Color color = activo ? AppColors.success : AppColors.gray500;
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(color: AppColors.surfaceCard, borderRadius: BorderRadius.circular(6)),
            child: Text(
              etiquetaVehiculo(item.vehiculo),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption.copyWith(color: AppColors.onSurface, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 2),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: const Icon(Icons.airport_shuttle_rounded, size: 16, color: Colors.white),
          ),
        ],
      ),
    );
  }
}
