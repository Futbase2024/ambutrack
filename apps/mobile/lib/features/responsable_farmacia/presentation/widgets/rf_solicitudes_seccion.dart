import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';
import '../../../../core/widgets/jefatura/jefatura_motivo_dialog.dart';
import '../../../caducidades/presentation/widgets/lista/solicitud_reposicion_tarjeta.dart';
import '../cubit/rf_solicitudes_cubit.dart';
import 'rf_servir_sheet.dart';

/// Bandeja de solicitudes de reposición (pendientes primero) con Servir / Rechazar
class RfSolicitudesSeccion extends StatelessWidget {
  const RfSolicitudesSeccion({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RfSolicitudesCubit, RfSolicitudesState>(
      builder: (BuildContext context, RfSolicitudesState state) {
        final String? error = state.error;
        final int pendientes = state.pendientes.length;
        return JefaturaSeccion(
          titulo: 'Solicitudes de reposición',
          icono: Icons.inventory_2_outlined,
          color: pendientes > 0 ? AppColors.warning : AppColors.primary,
          accion: pendientes > 0
              ? IntrinsicWidth(child: AppBadgeEstado(estilo: AppBadgeEstilo.aviso('$pendientes')))
              : null,
          child: switch ((state.cargando, error, state.solicitudes.isEmpty)) {
            (true, _, _) => const Center(child: CircularProgressIndicator()),
            (_, final String e?, _) => JefaturaVacio(e),
            (_, _, true) => const JefaturaVacio('No hay solicitudes'),
            _ => Column(
              children: <Widget>[
                for (final GrupoSolicitudesReposicion g in GrupoSolicitudesReposicion.agrupar(state.solicitudes))
                  g.esPedido ? _GrupoPedido(grupo: g) : _FilaSolicitud(solicitud: g.primera),
              ],
            ),
          },
        );
      },
    );
  }
}

/// Varias líneas de un mismo pedido: cabecera con vehículo, solicitante y observaciones, y cada línea debajo
class _GrupoPedido extends StatelessWidget {
  const _GrupoPedido({required this.grupo});

  final GrupoSolicitudesReposicion grupo;

  @override
  Widget build(BuildContext context) {
    final SolicitudReposicionEntity p = grupo.primera;
    final TextStyle detalle = AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
      decoration: BoxDecoration(
        color: AppColors.primarySoft.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(12),
        border: const Border(left: BorderSide(color: AppColors.primary, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Pedido de ${grupo.solicitudes.length} productos · ${p.matricula ?? ''}',
            style: AppTextStyles.body.copyWith(color: AppColors.primary, fontWeight: FontWeight.w700),
          ),
          Text(
            '${grupo.pendientes} pendientes · ${antiguedad(p.createdAt)}'
            '${p.solicitanteNombre == null ? '' : ' · ${p.solicitanteNombre}'}',
            style: detalle,
          ),
          if (p.observaciones != null)
            Text('"${p.observaciones}"', style: AppTextStyles.caption.copyWith(color: AppColors.onSurface)),
          const SizedBox(height: 8),
          for (final SolicitudReposicionEntity s in grupo.solicitudes) _FilaSolicitud(solicitud: s, enPedido: true),
        ],
      ),
    );
  }
}

class _FilaSolicitud extends StatelessWidget {
  const _FilaSolicitud({required this.solicitud, this.enPedido = false});

  final SolicitudReposicionEntity solicitud;

  /// Dentro de un pedido: vehículo, solicitante y observaciones ya salen en la cabecera
  final bool enPedido;

  @override
  Widget build(BuildContext context) {
    final SolicitudReposicionEntity s = solicitud;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  (s.productoNombre ?? 'Material').toUpperCase(),
                  style: AppTextStyles.body.copyWith(color: AppColors.onSurface, fontWeight: FontWeight.w600),
                ),
              ),
              IntrinsicWidth(child: AppBadgeEstado(estilo: estiloSolicitudReposicion(s.estado))),
            ],
          ),
          Text(
            enPedido
                ? '${s.cantidad} uds · ${s.causa.nombre}'
                : '${s.cantidad} uds · ${s.matricula ?? ''} · ${s.causa.nombre} · ${antiguedad(s.createdAt)}',
            style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
          ),
          if (!enPedido && s.solicitanteNombre != null)
            Text(s.solicitanteNombre!, style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
          if (!enPedido && s.observaciones != null)
            Text('"${s.observaciones}"', style: AppTextStyles.caption.copyWith(color: AppColors.onSurface)),
          if (s.notaResolucion != null)
            Text(
              'Atendida: ${s.notaResolucion}',
              style: AppTextStyles.caption.copyWith(color: AppColors.success),
            ),
          if (s.pendiente) _AccionesSolicitud(solicitud: s),
        ],
      ),
    );
  }
}

/// Rechazar / Sin almacén / Servir de una solicitud pendiente
class _AccionesSolicitud extends StatelessWidget {
  const _AccionesSolicitud({required this.solicitud});

  final SolicitudReposicionEntity solicitud;

  @override
  Widget build(BuildContext context) {
    final bool procesando = context.select((RfSolicitudesCubit c) => c.state.procesando);
    return Wrap(
      alignment: WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      children: <Widget>[
        TextButton(
          onPressed: procesando ? null : () => _rechazar(context),
          child: Text('Rechazar', style: AppTextStyles.body.copyWith(color: AppColors.error)),
        ),
        TextButton(
          onPressed: procesando ? null : () => _atenderSinAlmacen(context),
          child: Text('Sin almacén', style: AppTextStyles.body.copyWith(color: AppColors.secondary)),
        ),
        FilledButton.icon(
          onPressed: procesando ? null : () => mostrarServirSheet(context, solicitud),
          icon: const Icon(Icons.local_shipping_outlined),
          label: const Text('Servir'),
          style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
        ),
      ],
    );
  }

  Future<void> _atenderSinAlmacen(BuildContext context) async {
    final RfSolicitudesCubit cubit = context.read<RfSolicitudesCubit>();
    final String? nota = await pedirMotivoJefatura(
      context,
      titulo: 'Atender sin almacén',
      mensaje: 'Se marcará como servida sin mover stock del almacén. '
          'Indica cómo se ha atendido (p. ej. cambio de botella por el proveedor).',
      confirmar: 'Atender',
      color: AppColors.secondary,
      icono: Icons.task_alt,
    );
    if (nota == null) {
      return;
    }
    final String? error = await cubit.atenderSinAlmacen(solicitud, nota);
    if (!context.mounted) {
      return;
    }
    await showProfessionalResultDialog(
      context,
      title: error == null ? 'Solicitud atendida' : 'Error',
      message: error ?? 'Se ha avisado al solicitante.',
      icon: error == null ? Icons.check_circle_outline : Icons.error_outline,
      iconColor: error == null ? AppColors.success : AppColors.error,
    );
  }

  Future<void> _rechazar(BuildContext context) async {
    final RfSolicitudesCubit cubit = context.read<RfSolicitudesCubit>();
    final String? motivo = await pedirMotivoJefatura(
      context,
      titulo: 'Rechazar solicitud',
      mensaje: 'El técnico recibirá el motivo del rechazo.',
      confirmar: 'Rechazar',
    );
    if (motivo == null) {
      return;
    }
    final String? error = await cubit.rechazar(solicitud, motivo);
    if (!context.mounted) {
      return;
    }
    await showProfessionalResultDialog(
      context,
      title: error == null ? 'Solicitud rechazada' : 'Error',
      message: error ?? 'Se ha avisado al solicitante.',
      icon: error == null ? Icons.check_circle_outline : Icons.error_outline,
      iconColor: error == null ? AppColors.success : AppColors.error,
    );
  }
}
