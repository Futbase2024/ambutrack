import 'dart:async';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/features/taller/presentation/bloc/orden_reparacion_bloc.dart';
import 'package:ambutrack_web/features/taller/presentation/bloc/orden_reparacion_event.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/mecanicos/taller_permisos.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/ordenes/confirmar_averia_dialog.dart';
import 'package:ambutrack_web/features/vehiculos/domain/repositories/incidencia_vehiculo_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Aviso "Pendiente de confirmar la avería" para órdenes finalizadas cuya
/// avería aún no está resuelta. El jefe puede confirmarla desde aquí; al
/// resolverla, la BD cierra sola la orden finalizada.
///
/// Requiere un [OrdenReparacionBloc] en el contexto (para refrescar la orden).
class OrdenAveriaPendienteAviso extends StatefulWidget {
  const OrdenAveriaPendienteAviso({required this.orden, super.key});

  final OrdenReparacionEntity orden;

  @override
  State<OrdenAveriaPendienteAviso> createState() => _OrdenAveriaPendienteAvisoState();
}

class _OrdenAveriaPendienteAvisoState extends State<OrdenAveriaPendienteAviso> {
  IncidenciaVehiculoEntity? _averia;

  bool get _aplica => widget.orden.estado == EstadoOrdenReparacion.finalizada && widget.orden.incidenciaId != null;

  @override
  void initState() {
    super.initState();
    unawaited(_cargar());
  }

  @override
  void didUpdateWidget(OrdenAveriaPendienteAviso oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.orden.id != widget.orden.id || oldWidget.orden.estado != widget.orden.estado) {
      setState(() => _averia = null);
      unawaited(_cargar());
    }
  }

  Future<void> _cargar() async {
    if (!_aplica) {
      return;
    }
    try {
      final IncidenciaVehiculoEntity averia = await getIt<IncidenciaVehiculoRepository>().getById(
        widget.orden.incidenciaId!,
      );
      if (mounted) {
        setState(() => _averia = averia);
      }
    } catch (e) {
      debugPrint('⚠️ OrdenAveriaPendienteAviso: No se pudo cargar la avería: $e');
    }
  }

  Future<void> _confirmar(IncidenciaVehiculoEntity averia) async {
    final OrdenReparacionBloc bloc = context.read<OrdenReparacionBloc>();
    final bool? ok = await showConfirmarAveriaDialog(context, orden: widget.orden, averia: averia);
    if (ok != true || !mounted) {
      return;
    }
    bloc.add(const OrdenReparacionLoadRequested(silent: true));
    await showResultDialog(
      context: context,
      title: 'Avería confirmada',
      message: 'La avería queda resuelta y la orden se ha cerrado.',
      type: ResultType.success,
      durationMs: 2000,
    );
  }

  @override
  Widget build(BuildContext context) {
    final IncidenciaVehiculoEntity? a = _averia;
    final bool pendiente = a != null && a.estado != EstadoIncidencia.resuelta && a.estado != EstadoIncidencia.cerrada;
    if (!_aplica || !pendiente) {
      return const SizedBox.shrink();
    }
    return _AvisoPendiente(averia: a, onConfirmar: TallerPermisos.esJefe() ? () => _confirmar(a) : null);
  }
}

class _AvisoPendiente extends StatelessWidget {
  const _AvisoPendiente({required this.averia, required this.onConfirmar});

  final IncidenciaVehiculoEntity averia;

  /// null si el usuario no es jefe (solo ve el aviso)
  final VoidCallback? onConfirmar;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: AppSizes.spacingSmall),
      padding: const EdgeInsets.all(AppSizes.paddingMedium),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.pending_actions_outlined, color: AppColors.warning, size: 22),
          const SizedBox(width: AppSizes.spacingSmall),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'Pendiente de confirmar la avería',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.warning),
                ),
                Text(
                  onConfirmar == null
                      ? '"${averia.titulo}" — la confirma el jefe de mantenimiento.'
                      : '"${averia.titulo}" — revisa los trabajos y confirma la resolución.',
                  style: const TextStyle(fontSize: 12, color: AppColors.gray700),
                ),
              ],
            ),
          ),
          if (onConfirmar != null) ...<Widget>[
            const SizedBox(width: AppSizes.spacingSmall),
            FilledButton.icon(
              onPressed: onConfirmar,
              icon: const Icon(Icons.task_alt, size: 16),
              label: const Text('Confirmar avería'),
              style: FilledButton.styleFrom(backgroundColor: AppColors.success, foregroundColor: Colors.white),
            ),
          ],
        ],
      ),
    );
  }
}
