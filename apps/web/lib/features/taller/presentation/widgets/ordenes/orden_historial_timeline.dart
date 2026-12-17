import 'dart:async';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/features/taller/domain/repositories/orden_reparacion_repository.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/ordenes/orden_ui_helpers.dart';
import 'package:flutter/material.dart';

/// Línea de tiempo de estados de una orden (`fn_taller_historial_orden`).
/// Se recarga cuando cambia [estado] (tras un cambio de estado).
class OrdenHistorialTimeline extends StatefulWidget {
  const OrdenHistorialTimeline({required this.ordenId, required this.estado, super.key});

  final String ordenId;
  final EstadoOrdenReparacion estado;

  @override
  State<OrdenHistorialTimeline> createState() => _OrdenHistorialTimelineState();
}

class _OrdenHistorialTimelineState extends State<OrdenHistorialTimeline> {
  List<CambioEstadoOrdenEntity>? _pasos;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_cargar());
  }

  @override
  void didUpdateWidget(OrdenHistorialTimeline oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ordenId != widget.ordenId || oldWidget.estado != widget.estado) {
      unawaited(_cargar());
    }
  }

  Future<void> _cargar() async {
    try {
      final List<CambioEstadoOrdenEntity> pasos = await getIt<OrdenReparacionRepository>().getHistorial(widget.ordenId);
      if (mounted) {
        setState(() {
          _pasos = pasos;
          _error = null;
        });
      }
    } catch (e) {
      debugPrint('❌ OrdenHistorialTimeline: Error cargando historial: $e');
      if (mounted) {
        setState(() => _error = mensajeErrorOrden(e.toString()));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<CambioEstadoOrdenEntity>? pasos = _pasos;
    if (_error != null) {
      return _TimelineMensaje(texto: 'No se pudo cargar la línea de tiempo: $_error', color: AppColors.error);
    }
    if (pasos == null) {
      return const Padding(
        padding: EdgeInsets.all(AppSizes.paddingMedium),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    if (pasos.isEmpty) {
      return const _TimelineMensaje(texto: 'Sin cambios de estado registrados', color: AppColors.gray500);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (int i = 0; i < pasos.length; i++) _TimelinePaso(paso: pasos[i], ultimo: i == pasos.length - 1),
      ],
    );
  }
}

class _TimelinePaso extends StatelessWidget {
  const _TimelinePaso({required this.paso, required this.ultimo});

  final CambioEstadoOrdenEntity paso;
  final bool ultimo;

  @override
  Widget build(BuildContext context) {
    final Color color = estadoOrdenColor(paso.estado);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SizedBox(
            width: 20,
            child: Column(
              children: <Widget>[
                const SizedBox(height: 4),
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                ),
                if (!ultimo) Expanded(child: Container(width: 2, color: AppColors.gray200)),
              ],
            ),
          ),
          const SizedBox(width: AppSizes.spacingSmall),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: AppSizes.spacingMedium),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    paso.estado.displayName,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: color),
                  ),
                  Text(
                    '${formatFechaHora(paso.fecha)} · ${paso.usuarioNombre ?? 'Sistema'}',
                    style: const TextStyle(fontSize: 12, color: AppColors.gray500),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineMensaje extends StatelessWidget {
  const _TimelineMensaje({required this.texto, required this.color});

  final String texto;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSizes.paddingSmall),
      child: Text(texto, style: TextStyle(fontSize: 13, color: color)),
    );
  }
}
