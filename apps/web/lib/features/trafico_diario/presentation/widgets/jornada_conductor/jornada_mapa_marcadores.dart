import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/jornada_conductor/jornada_format.dart';
import 'package:material_ui/material_ui.dart';

// Marcadores y leyenda compartidos por los mapas de la jornada

/// Origen numerado de un traslado (mismo número que en la lista)
class MarcadorOrigen extends StatelessWidget {
  const MarcadorOrigen({required this.orden, this.color = AppColors.primary, super.key});

  final int orden;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: Text(
        '$orden',
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white),
      ),
    );
  }
}

/// Destino de un traslado
class MarcadorDestino extends StatelessWidget {
  const MarcadorDestino({this.color = AppColors.primary, super.key});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 3),
      ),
    );
  }
}

/// Punto real marcado por el conductor en la app (en origen, finalizado…)
class MarcadorHito extends StatelessWidget {
  const MarcadorHito({required this.texto, super.key});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: texto,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.secondary,
          borderRadius: BorderRadius.circular(3),
          border: Border.all(color: Colors.white, width: 1.5),
        ),
      ),
    );
  }
}

/// Última posición GPS del vehículo
class MarcadorVehiculo extends StatelessWidget {
  const MarcadorVehiculo({required this.hora, super.key});

  final DateTime hora;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Última posición GPS: ${JornadaFormat.hhmm(hora)}',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.secondary,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
        ),
        child: const Icon(Icons.local_shipping, size: 15, color: Colors.white),
      ),
    );
  }
}

/// Leyenda de colores de los mapas de la jornada
class LeyendaMapaJornada extends StatelessWidget {
  const LeyendaMapaJornada({this.detallada = false, super.key});

  /// Incluye los desplazamientos entre servicios y los puntos marcados en la app
  final bool detallada;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 4,
      children: <Widget>[
        const _ItemLeyenda(color: AppColors.primary, texto: 'Ruta planificada'),
        const _ItemLeyenda(color: AppColors.secondary, texto: 'Recorrido GPS real'),
        if (detallada) ...const <Widget>[
          _ItemLeyenda(color: AppColors.gray400, texto: 'Entre servicios'),
          _ItemLeyenda(color: AppColors.secondary, texto: 'Punto marcado en la app', punto: true),
        ],
      ],
    );
  }
}

class _ItemLeyenda extends StatelessWidget {
  const _ItemLeyenda({required this.color, required this.texto, this.punto = false});

  final Color color;
  final String texto;
  final bool punto;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(width: punto ? 9 : 14, height: punto ? 9 : 3, color: color),
        const SizedBox(width: 4),
        Text(texto, style: const TextStyle(fontSize: 11, color: AppColors.gray600)),
      ],
    );
  }
}
