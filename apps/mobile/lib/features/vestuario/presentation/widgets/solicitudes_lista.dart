import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/states/states.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import 'vestuario_comunes.dart';

/// Lista de solicitudes de vestuario, con opción de cancelar las pendientes
class SolicitudesLista extends StatelessWidget {
  const SolicitudesLista({required this.solicitudes, required this.onCancelar, required this.onRefrescar, super.key});

  final List<SolicitudVestuarioEntity> solicitudes;
  final ValueChanged<SolicitudVestuarioEntity> onCancelar;
  final Future<void> Function() onRefrescar;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefrescar,
      child: solicitudes.isEmpty
          ? const AppEmptyState(
              icon: Icons.inventory_2_outlined,
              title: 'Sin solicitudes',
              message: 'Pide prendas, reposiciones o cambios de talla desde tu vestuario.',
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: solicitudes.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, int i) => _SolicitudTarjeta(solicitud: solicitudes[i], onCancelar: onCancelar),
            ),
    );
  }
}

class _SolicitudTarjeta extends StatelessWidget {
  const _SolicitudTarjeta({required this.solicitud, required this.onCancelar});

  final SolicitudVestuarioEntity solicitud;
  final ValueChanged<SolicitudVestuarioEntity> onCancelar;

  static final DateFormat _fecha = DateFormat('dd/MM/yyyy HH:mm');

  @override
  Widget build(BuildContext context) {
    final DateTime? creada = solicitud.createdAt;
    final String detalle = <String>[
      if (solicitud.talla != null) 'Talla ${solicitud.talla}',
      'x${solicitud.cantidad}',
      if (creada != null) _fecha.format(creada.toLocal()),
    ].join(' · ');
    final String? rechazo = solicitud.motivoRechazo;
    return AppTarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _Cabecera(solicitud: solicitud),
          const SizedBox(height: 8),
          Text(detalle, style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
          if (solicitud.motivo != null) ...<Widget>[
            const SizedBox(height: 4),
            Text('"${solicitud.motivo}"', style: AppTextStyles.bodySmall.copyWith(fontStyle: FontStyle.italic)),
          ],
          if (solicitud.estado == EstadoSolicitudVestuario.rechazada && rechazo != null) ...<Widget>[
            const SizedBox(height: 6),
            Text('Motivo del rechazo: $rechazo', style: AppTextStyles.bodySmall.copyWith(color: AppColors.error)),
          ],
          if (solicitud.estado == EstadoSolicitudVestuario.pendiente)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => onCancelar(solicitud),
                icon: const Icon(Icons.close, size: 18),
                label: const Text('Cancelar solicitud'),
                style: TextButton.styleFrom(foregroundColor: AppColors.error, minimumSize: const Size(48, 48)),
              ),
            ),
        ],
      ),
    );
  }
}

/// Icono del tipo, prenda, tipo de solicitud y badge de estado
class _Cabecera extends StatelessWidget {
  const _Cabecera({required this.solicitud});

  final SolicitudVestuarioEntity solicitud;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(8)),
          child: Icon(iconoTipoSolicitud(solicitud.tipo), size: 22, color: AppColors.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                capitalizar(solicitud.prenda),
                style: AppTextStyles.body.copyWith(color: AppColors.onSurface, fontWeight: FontWeight.w600),
              ),
              Text(solicitud.tipo.label, style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
            ],
          ),
        ),
        const SizedBox(width: 8),
        AppBadgeEstado(estilo: estiloEstadoSolicitud(solicitud.estado)),
      ],
    );
  }
}
