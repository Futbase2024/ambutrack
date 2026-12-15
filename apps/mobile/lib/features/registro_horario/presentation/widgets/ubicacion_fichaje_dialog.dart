import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_sizes.dart';
import '../../../../core/theme/app_text_styles.dart';
import 'ubicacion/ubicacion_fichaje_header.dart';
import 'ubicacion/ubicacion_fichaje_mapa.dart';

/// Diálogo profesional que muestra la ubicación del fichaje en un mapa
///
/// Características:
/// - Mapa interactivo con marcador de ubicación
/// - Información del fichaje (tipo, fecha/hora, precisión GPS)
/// - Diseño profesional con bordes redondeados
/// - Botón de cierre
class UbicacionFichajeDialog extends StatelessWidget {
  const UbicacionFichajeDialog({
    required this.registro,
    super.key,
  });

  final RegistroHorarioEntity registro;

  @override
  Widget build(BuildContext context) {
    // Validar que existan coordenadas
    if (registro.latitud == null || registro.longitud == null) {
      return const _UbicacionNoDisponibleDialog();
    }

    final latLng = LatLng(registro.latitud!, registro.longitud!);
    final precision = registro.precisionGps ?? 50.0;
    final esEntrada = registro.tipo.toLowerCase() == 'entrada';
    // Color según el tipo de fichaje
    final color = esEntrada ? AppColors.success : AppColors.error;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusLarge)),
      child: SafeArea(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 400, maxHeight: 600),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              UbicacionFichajeHeader(
                esEntrada: esEntrada,
                color: color,
                fechaHora: registro.fechaHora,
                precision: precision,
              ),
              Flexible(
                child: UbicacionFichajeMapa(
                  latLng: latLng,
                  precision: precision,
                  color: color,
                  esEntrada: esEntrada,
                ),
              ),
              UbicacionFichajeFooter(latitud: registro.latitud!, longitud: registro.longitud!),
            ],
          ),
        ),
      ),
    );
  }
}

/// Diálogo cuando el registro no tiene coordenadas
class _UbicacionNoDisponibleDialog extends StatelessWidget {
  const _UbicacionNoDisponibleDialog();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusLarge)),
      child: const SafeArea(
        child: Padding(
          padding: EdgeInsets.all(AppSizes.paddingLarge),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(Icons.location_off, size: AppSizes.iconXLarge, color: AppColors.warning),
              SizedBox(height: AppSizes.spacingMedium),
              Text('Ubicación No Disponible', style: AppTextStyles.titleSmall),
              SizedBox(height: AppSizes.spacingSmall),
              Text(
                'Este registro no tiene coordenadas GPS guardadas.',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodySmall,
              ),
              SizedBox(height: AppSizes.spacingLarge),
              BotonCerrarUbicacion(),
            ],
          ),
        ),
      ),
    );
  }
}
