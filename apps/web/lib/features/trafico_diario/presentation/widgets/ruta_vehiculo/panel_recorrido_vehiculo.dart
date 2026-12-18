import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/ruta_vehiculo/controles_reproduccion.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/ruta_vehiculo/lista_paradas_recorrido.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/ruta_vehiculo/reproduccion_recorrido.dart';
import 'package:flutter/material.dart';

/// Detalle del vehículo seleccionado en el mapa: datos, modo (planificado / GPS real),
/// reproducción y paradas en orden.
class PanelRecorridoVehiculo extends StatelessWidget {
  const PanelRecorridoVehiculo({
    required this.repro,
    required this.color,
    required this.titulo,
    required this.nombre,
    required this.lugar,
    required this.onParada,
    required this.onDetalle,
    required this.onCerrar,
    super.key,
  });

  final ReproduccionRecorrido repro;
  final Color color;

  /// "MATRÍCULA · CONDUCTOR"
  final String titulo;
  final String Function(TrasladoEntity t) nombre;
  final String Function(TrasladoEntity t, {required bool origen}) lugar;

  /// Pulsar una parada: centrar el mapa en ella
  final ValueChanged<int> onParada;
  final ValueChanged<TrasladoEntity> onDetalle;
  final VoidCallback onCerrar;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 380,
      constraints: const BoxConstraints(maxHeight: 470),
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border(left: BorderSide(color: color, width: 4)),
        boxShadow: <BoxShadow>[BoxShadow(color: AppColors.gray900.withValues(alpha: 0.15), blurRadius: 12)],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _Cabecera(repro: repro, color: color, titulo: titulo, onCerrar: onCerrar),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: ControlesReproduccion(repro: repro, color: color),
          ),
          const Divider(height: 16),
          Flexible(
            child: ListaParadasRecorrido(
              repro: repro,
              color: color,
              nombre: nombre,
              lugar: lugar,
              onParada: onParada,
              onDetalle: onDetalle,
            ),
          ),
        ],
      ),
    );
  }
}

class _Cabecera extends StatelessWidget {
  const _Cabecera({required this.repro, required this.color, required this.titulo, required this.onCerrar});

  final ReproduccionRecorrido repro;
  final Color color;
  final String titulo;
  final VoidCallback onCerrar;

  String get _resumen {
    final int traslados = repro.recorrido.paradas.length ~/ 2;
    final String km = repro.cargandoCarretera
        ? 'calculando trazado…'
        : repro.kmCarretera == null
            ? 'trazado en línea recta'
            : '${repro.kmCarretera!.toStringAsFixed(1)} km por carretera';
    return '$traslados traslados · ${repro.recorrido.paradas.length} paradas · $km';
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Icon(Icons.airport_shuttle, color: color),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                titulo.isEmpty ? 'Vehículo' : titulo,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.gray900),
              ),
              Text(_resumen, style: const TextStyle(fontSize: 12, color: AppColors.gray600)),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Cerrar',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.close, size: 18, color: AppColors.gray600),
          onPressed: onCerrar,
        ),
      ],
    );
  }
}
