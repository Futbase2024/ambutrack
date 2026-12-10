import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../utils/jm_formato.dart';
import 'jm_comunes.dart';

/// Datos generales y kilometraje del vehículo
class JmVehiculoDatos extends StatelessWidget {
  const JmVehiculoDatos({super.key, required this.vehiculo});

  final VehiculoEntity vehiculo;

  @override
  Widget build(BuildContext context) {
    final double? km = vehiculo.kmActual;
    final int? kmProximo = vehiculo.kmProximoMantenimiento;
    final NumberFormat n = NumberFormat.decimalPattern('es');
    return JmSeccion(
      titulo: 'Datos',
      icono: Icons.airport_shuttle_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          JmBadge(estiloEstadoVehiculo(vehiculo.estado)),
          const SizedBox(height: 12),
          JmDato(etiqueta: 'Matrícula', valor: vehiculo.matricula.toUpperCase()),
          JmDato(etiqueta: 'Tipo', valor: vehiculo.tipoVehiculo),
          JmDato(etiqueta: 'Marca y modelo', valor: '${vehiculo.marca} ${vehiculo.modelo}'.trim()),
          if (km != null) JmDato(etiqueta: 'Kilómetros', valor: '${n.format(km.round())} km'),
          if (kmProximo != null) JmDato(etiqueta: 'Próx. revisión', valor: '${n.format(kmProximo)} km'),
          if ((vehiculo.ubicacionActual ?? '').isNotEmpty)
            JmDato(etiqueta: 'Ubicación', valor: vehiculo.ubicacionActual!),
        ],
      ),
    );
  }
}

/// Fechas de ITV, seguro, homologación y mantenimiento
class JmVehiculoFechas extends StatelessWidget {
  const JmVehiculoFechas({super.key, required this.vehiculo});

  final VehiculoEntity vehiculo;

  static String _fecha(DateTime? f) => f == null ? '—' : DateFormat('dd/MM/yyyy').format(f.toLocal());

  @override
  Widget build(BuildContext context) {
    return JmSeccion(
      titulo: 'ITV, seguro y revisiones',
      icono: Icons.event_note_rounded,
      child: Column(
        children: <Widget>[
          JmDato(etiqueta: 'Próxima ITV', valor: _fecha(vehiculo.proximaItv)),
          JmDato(etiqueta: 'Seguro hasta', valor: _fecha(vehiculo.fechaVencimientoSeguro)),
          JmDato(etiqueta: 'Homologación', valor: _fecha(vehiculo.fechaVencimientoHomologacion)),
          JmDato(etiqueta: 'Último mant.', valor: _fecha(vehiculo.ultimoMantenimiento)),
          JmDato(etiqueta: 'Próximo mant.', valor: _fecha(vehiculo.proximoMantenimiento)),
        ],
      ),
    );
  }
}
