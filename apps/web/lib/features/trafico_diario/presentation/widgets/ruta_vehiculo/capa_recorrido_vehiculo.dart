import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/ruta_vehiculo/reproduccion_recorrido.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// Capa del vehículo seleccionado: trazado (por carretera si se pudo calcular),
/// GPS real si se está reproduciendo, paradas numeradas y el vehículo en movimiento.
class CapaRecorridoVehiculo extends StatelessWidget {
  const CapaRecorridoVehiculo({required this.repro, required this.color, super.key});

  final ReproduccionRecorrido repro;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final bool gps = repro.modo == ModoReproduccion.gps;
    final List<LatLng> plan = repro.carretera.isNotEmpty ? repro.carretera : repro.recorrido.puntos;
    final LatLng? posicion = repro.posicion;
    final int actual = repro.paradaActual;
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        PolylineLayer<Object>(
          polylines: <Polyline<Object>>[
            Polyline<Object>(
              points: plan,
              color: color.withValues(alpha: gps ? 0.3 : 0.85),
              strokeWidth: gps ? 4 : 5,
              borderColor: Colors.white,
              borderStrokeWidth: 1.5,
            ),
            if (gps) Polyline<Object>(points: repro.linea.trazado, color: AppColors.gray900, strokeWidth: 3),
          ],
        ),
        MarkerLayer(
          markers: <Marker>[
            for (int i = 0; i < repro.recorrido.paradas.length; i++)
              Marker(
                point: repro.recorrido.paradas[i].punto,
                width: 24,
                height: 24,
                alignment: Alignment.topRight,
                child: _NumeroParada(
                  numero: i + 1,
                  color: color,
                  recoger: repro.recorrido.paradas[i].recoger,
                  hecha: i <= actual,
                ),
              ),
            if (posicion != null)
              Marker(point: posicion, width: 34, height: 34, child: _Vehiculo(color: gps ? AppColors.gray900 : color)),
          ],
        ),
      ],
    );
  }
}

class _NumeroParada extends StatelessWidget {
  const _NumeroParada({required this.numero, required this.color, required this.recoger, required this.hecha});

  final int numero;
  final Color color;
  final bool recoger;

  /// Ya alcanzada en la reproducción
  final bool hecha;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: recoger ? 'Recoger' : 'Dejar',
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: hecha ? color : Colors.white,
          // Recoger: círculo; dejar: cuadrado
          shape: recoger ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: recoger ? null : BorderRadius.circular(5),
          border: Border.all(color: color, width: 2),
        ),
        child: Text(
          '$numero',
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: hecha ? Colors.white : color),
        ),
      ),
    );
  }
}

class _Vehiculo extends StatelessWidget {
  const _Vehiculo({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 3),
        boxShadow: <BoxShadow>[BoxShadow(color: AppColors.gray900.withValues(alpha: 0.3), blurRadius: 6)],
      ),
      child: Icon(Icons.airport_shuttle, size: 18, color: color),
    );
  }
}
