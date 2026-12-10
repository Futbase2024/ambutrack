import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Pasos que se muestran en la línea de tiempo (Cerrada se fusiona con Resuelta)
const List<EstadoIncidencia> _pasos = <EstadoIncidencia>[
  EstadoIncidencia.reportada,
  EstadoIncidencia.enRevision,
  EstadoIncidencia.enReparacion,
  EstadoIncidencia.resuelta,
];

String _titulo(EstadoIncidencia e) => switch (e) {
  EstadoIncidencia.reportada => 'Abierta',
  EstadoIncidencia.enRevision => 'En revisión',
  EstadoIncidencia.enReparacion => 'En taller',
  EstadoIncidencia.resuelta || EstadoIncidencia.cerrada => 'Resuelta',
};

IconData _icono(EstadoIncidencia e) => switch (e) {
  EstadoIncidencia.reportada => Icons.flag_outlined,
  EstadoIncidencia.enRevision => Icons.search_rounded,
  EstadoIncidencia.enReparacion => Icons.home_repair_service_outlined,
  EstadoIncidencia.resuelta || EstadoIncidencia.cerrada => Icons.task_alt_rounded,
};

int _indice(EstadoIncidencia e) => e == EstadoIncidencia.cerrada ? 3 : _pasos.indexOf(e);

/// "Estado actual": pasos completados (con fecha y quién), el actual destacado y los pendientes en gris
class JmLineaTiempo extends StatelessWidget {
  const JmLineaTiempo({super.key, required this.estadoActual, required this.historial});

  final EstadoIncidencia estadoActual;
  final List<CambioEstadoIncidenciaEntity> historial;

  /// Último cambio registrado que llevó a cada paso
  CambioEstadoIncidenciaEntity? _cambioDe(EstadoIncidencia paso) {
    CambioEstadoIncidenciaEntity? ultimo;
    for (final CambioEstadoIncidenciaEntity c in historial) {
      if (_indice(c.estado) == _indice(paso)) {
        ultimo = c;
      }
    }
    return ultimo;
  }

  @override
  Widget build(BuildContext context) {
    final int actual = _indice(estadoActual);
    return Column(
      children: <Widget>[
        for (int i = 0; i < _pasos.length; i++)
          _Paso(
            paso: _pasos[i],
            cambio: i <= actual ? _cambioDe(_pasos[i]) : null,
            hecho: i < actual,
            actual: i == actual,
            ultimo: i == _pasos.length - 1,
          ),
      ],
    );
  }
}

class _Paso extends StatelessWidget {
  const _Paso({
    required this.paso,
    required this.cambio,
    required this.hecho,
    required this.actual,
    required this.ultimo,
  });

  final EstadoIncidencia paso;
  final CambioEstadoIncidenciaEntity? cambio;
  final bool hecho;
  final bool actual;
  final bool ultimo;

  String? get _detalle {
    final CambioEstadoIncidenciaEntity? c = cambio;
    if (c == null) {
      return null;
    }
    final String fecha = DateFormat('d MMM, HH:mm', 'es').format(c.fecha);
    final String? quien = c.usuarioNombre;
    return (quien == null || quien.isEmpty) ? fecha : '$fecha · $quien';
  }

  @override
  Widget build(BuildContext context) {
    final bool activo = hecho || actual;
    final Color color = actual ? AppColors.primary : (hecho ? AppColors.success : AppColors.outline);
    final String? detalle = _detalle;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Column(
            children: <Widget>[
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: activo ? color : AppColors.surfaceSubtle,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  hecho ? Icons.check_rounded : _icono(paso),
                  size: 16,
                  color: activo ? Colors.white : AppColors.onSurfaceMuted,
                ),
              ),
              if (!ultimo) Expanded(child: Container(width: 2, color: hecho ? AppColors.success : AppColors.outline)),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: 4, bottom: ultimo ? 0 : 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    _titulo(paso),
                    style: AppTextStyles.bodySmall.copyWith(
                      color: activo ? AppColors.onSurface : AppColors.onSurfaceMuted,
                      fontWeight: actual ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  if (detalle != null)
                    Text(detalle, style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
