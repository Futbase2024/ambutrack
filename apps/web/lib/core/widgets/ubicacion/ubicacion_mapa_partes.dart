import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// Chincheta del minimapa
class UbicacionChincheta {
  const UbicacionChincheta._();

  static Marker marker(LatLng punto) => Marker(
    point: punto,
    width: 36,
    height: 36,
    alignment: Alignment.topCenter,
    child: const Icon(Icons.location_on, size: 36, color: AppColors.error),
  );
}

/// Atribución obligatoria de OpenStreetMap
class UbicacionAtribucion extends StatelessWidget {
  const UbicacionAtribucion({super.key});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomRight,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
        color: Colors.white.withValues(alpha: 0.8),
        child: const Text('© OpenStreetMap', style: TextStyle(fontSize: 10, color: AppColors.gray700)),
      ),
    );
  }
}

/// Estado del punto + acciones (buscar, dar por buena, quitar)
class UbicacionBarra extends StatelessWidget {
  const UbicacionBarra({
    required this.ubicacion,
    required this.buscando,
    required this.error,
    required this.onBuscar,
    required this.onConfirmar,
    required this.onQuitar,
    super.key,
  });

  final UbicacionDireccionEntity? ubicacion;
  final bool buscando;
  final String? error;
  final VoidCallback onBuscar;
  final VoidCallback onConfirmar;
  final VoidCallback onQuitar;

  @override
  Widget build(BuildContext context) {
    final UbicacionDireccionEntity? u = ubicacion;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            UbicacionEstadoBadge(ubicacion: u),
            const Spacer(),
            TextButton.icon(
              onPressed: buscando ? null : onBuscar,
              icon: buscando
                  ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.travel_explore, size: 16),
              label: const Text('Buscar dirección'),
            ),
            if (u != null && !u.revisada)
              TextButton.icon(
                onPressed: onConfirmar,
                icon: const Icon(Icons.check_circle_outline, size: 16, color: AppColors.success),
                label: const Text('Dar por buena', style: TextStyle(color: AppColors.success)),
              ),
            if (u != null)
              IconButton(
                tooltip: 'Quitar ubicación',
                visualDensity: VisualDensity.compact,
                onPressed: onQuitar,
                icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.gray600),
              ),
          ],
        ),
        Text(
          error ?? 'Pulsa en el mapa para colocar la chincheta en el portal exacto.',
          style: TextStyle(fontSize: 11.5, color: error == null ? AppColors.gray500 : AppColors.error),
        ),
      ],
    );
  }
}

/// "Sin ubicar" / "Sin revisar" / "Revisada", ajustado al texto
class UbicacionEstadoBadge extends StatelessWidget {
  const UbicacionEstadoBadge({required this.ubicacion, super.key});

  final UbicacionDireccionEntity? ubicacion;

  @override
  Widget build(BuildContext context) {
    final UbicacionDireccionEntity? u = ubicacion;
    final (String texto, Color color, IconData icono) = u == null
        ? ('Sin ubicar', AppColors.gray600, Icons.location_off_outlined)
        : u.revisada
        ? ('Revisada', AppColors.success, Icons.verified_outlined)
        : ('Sin revisar', AppColors.warning, Icons.help_outline);
    return Align(
      alignment: Alignment.centerLeft,
      child: IntrinsicWidth(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icono, size: 14, color: color),
              const SizedBox(width: 4),
              Text(texto, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Botón para abrir el minimapa a pantalla completa
class UbicacionBotonPantallaCompleta extends StatelessWidget {
  const UbicacionBotonPantallaCompleta({required this.onPressed, super.key});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topRight,
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Material(
          color: Colors.white,
          elevation: 2,
          borderRadius: BorderRadius.circular(6),
          child: IconButton(
            tooltip: 'Pantalla completa',
            visualDensity: VisualDensity.compact,
            onPressed: onPressed,
            icon: const Icon(Icons.fullscreen, size: 20, color: AppColors.gray700),
          ),
        ),
      ),
    );
  }
}
