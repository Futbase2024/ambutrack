import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';

/// Mapa con marcador y círculo de precisión del fichaje
class UbicacionFichajeMapa extends StatelessWidget {
  const UbicacionFichajeMapa({
    required this.latLng,
    required this.precision,
    required this.color,
    required this.esEntrada,
    super.key,
  });

  final LatLng latLng;
  final double precision;
  final Color color;
  final bool esEntrada;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      child: FlutterMap(
        options: MapOptions(
          initialCenter: latLng,
          initialZoom: 16.0,
          minZoom: 10.0,
          maxZoom: 18.0,
        ),
        children: <Widget>[
          // Capa de tiles (OpenStreetMap)
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.emertrack.app',
            maxZoom: 19,
            tileBuilder: (context, tileWidget, tile) {
              return ColorFiltered(
                colorFilter: ColorFilter.mode(
                  AppColors.gray500.withValues(alpha: 0.1),
                  BlendMode.saturation,
                ),
                child: tileWidget,
              );
            },
          ),
          // Círculo de precisión GPS
          CircleLayer(
            circles: <CircleMarker>[
              CircleMarker(
                point: latLng,
                radius: precision,
                useRadiusInMeter: true,
                color: color.withValues(alpha: 0.15),
                borderColor: color.withValues(alpha: 0.5),
                borderStrokeWidth: 2,
              ),
            ],
          ),
          // Marcador de ubicación
          MarkerLayer(
            markers: <Marker>[
              Marker(
                point: latLng,
                width: 40,
                height: 40,
                child: Container(
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(esEntrada ? Icons.login : Icons.logout, color: Colors.white, size: 20),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Pie con coordenadas y botón de cierre
class UbicacionFichajeFooter extends StatelessWidget {
  const UbicacionFichajeFooter({required this.latitud, required this.longitud, super.key});

  final double latitud;
  final double longitud;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.gray100,
              borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                const Icon(Icons.location_on, size: AppSizes.iconSmall, color: AppColors.gray600),
                const SizedBox(width: AppSizes.spacingSmall),
                Text(
                  '${latitud.toStringAsFixed(6)}, ${longitud.toStringAsFixed(6)}',
                  style: AppTextStyles.caption.copyWith(color: AppColors.gray700, fontFamily: 'monospace'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSizes.spacingMedium),
          const BotonCerrarUbicacion(),
        ],
      ),
    );
  }
}

/// Botón "Cerrar" a ancho completo
class BotonCerrarUbicacion extends StatelessWidget {
  const BotonCerrarUbicacion({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: () => Navigator.of(context).pop(),
        style: ElevatedButton.styleFrom(
          minimumSize: const Size.fromHeight(AppSizes.buttonHeightLarge),
          backgroundColor: AppColors.gray700,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14),
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        child: Text('Cerrar', style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600, color: Colors.white)),
      ),
    );
  }
}
