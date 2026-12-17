import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/solicitudes_reposicion_cubit.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/reposicion/rechazar_reposicion_dialog.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/reposicion/servir_reposicion_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

final DateFormat _fechaHora = DateFormat('dd/MM/yyyy HH:mm');

/// Una solicitud de reposición con sus datos y las acciones Servir / Sin almacén / Rechazar si está pendiente
class SolicitudReposicionFila extends StatelessWidget {
  const SolicitudReposicionFila({required this.solicitud, this.enPedido = false, super.key});

  final SolicitudReposicionEntity solicitud;

  /// Dentro de un pedido: vehículo, fecha, solicitante y observaciones ya salen en la cabecera
  final bool enPedido;

  @override
  Widget build(BuildContext context) {
    final SolicitudReposicionEntity s = solicitud;
    final bool procesando = context.select((SolicitudesReposicionCubit c) => c.state.procesando);
    final TextStyle detalle = GoogleFonts.inter(fontSize: 12, color: AppColors.onSurfaceMuted);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        (s.productoNombre ?? 'Material').toUpperCase(),
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _EstadoBadge(estado: s.estado),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  enPedido
                      ? '${s.cantidad} uds · ${s.causa.nombre}'
                      : '${s.cantidad} uds · ${s.matricula ?? ''} · ${s.causa.nombre} · '
                            '${_fechaHora.format(s.createdAt)}',
                  style: detalle,
                ),
                if (!enPedido && s.solicitanteNombre != null)
                  Text(s.solicitanteNombre!.toUpperCase(), style: detalle),
                if (!enPedido && s.observaciones != null)
                  Text('"${s.observaciones}"', style: detalle.copyWith(color: AppColors.onSurface)),
                if (s.motivoRechazo != null)
                  Text('Rechazo: ${s.motivoRechazo}', style: detalle.copyWith(color: AppColors.error)),
                if (s.notaResolucion != null)
                  Text('Atendida: ${s.notaResolucion}', style: detalle.copyWith(color: AppColors.success)),
              ],
            ),
          ),
          if (s.abierta) ...<Widget>[
            TextButton(
              onPressed: procesando ? null : () => _rechazar(context),
              child: const Text('Rechazar', style: TextStyle(color: AppColors.error)),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: procesando ? null : () => _atenderSinAlmacen(context),
              icon: const Icon(Icons.task_alt, size: 18),
              label: const Text('Sin almacén'),
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.secondary),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: procesando ? null : () => mostrarServirReposicionDialog(context, s),
              icon: const Icon(Icons.local_shipping_outlined, size: 18),
              label: const Text('Servir'),
              style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _atenderSinAlmacen(BuildContext context) async {
    final SolicitudesReposicionCubit cubit = context.read<SolicitudesReposicionCubit>();
    final String? nota = await pedirNotaAtencion(context, solicitud);
    if (nota == null) {
      return;
    }
    final String? error = await cubit.atenderSinAlmacen(solicitud, nota);
    if (!context.mounted) {
      return;
    }
    await showResultDialog(
      context: context,
      title: error == null ? 'Solicitud atendida' : 'Error',
      message: error ?? 'Se ha marcado como servida sin mover stock y se ha avisado al solicitante.',
      type: error == null ? ResultType.success : ResultType.error,
    );
  }

  Future<void> _rechazar(BuildContext context) async {
    final SolicitudesReposicionCubit cubit = context.read<SolicitudesReposicionCubit>();
    final String? motivo = await pedirMotivoRechazo(context, solicitud);
    if (motivo == null) {
      return;
    }
    final String? error = await cubit.rechazar(solicitud, motivo);
    if (!context.mounted) {
      return;
    }
    await showResultDialog(
      context: context,
      title: error == null ? 'Solicitud rechazada' : 'Error',
      message: error ?? 'Se ha avisado al solicitante del motivo.',
      type: error == null ? ResultType.success : ResultType.error,
    );
  }
}

class _EstadoBadge extends StatelessWidget {
  const _EstadoBadge({required this.estado});

  final EstadoSolicitudReposicion estado;

  @override
  Widget build(BuildContext context) {
    final Color color = switch (estado) {
      EstadoSolicitudReposicion.pendiente => AppColors.warning,
      EstadoSolicitudReposicion.preparada => AppColors.info,
      EstadoSolicitudReposicion.servida => AppColors.success,
      EstadoSolicitudReposicion.rechazada => AppColors.error,
      EstadoSolicitudReposicion.anulada => AppColors.gray500,
    };
    return Align(
      alignment: Alignment.centerLeft,
      widthFactor: 1,
      child: IntrinsicWidth(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            estado.nombre,
            style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: color),
          ),
        ),
      ),
    );
  }
}
