import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../../core/widgets/tarjetas/app_tarjeta.dart';

final DateFormat _fecha = DateFormat('dd/MM/yyyy HH:mm');

/// Badge del estado de una solicitud de reposición
AppBadgeEstilo estiloSolicitudReposicion(EstadoSolicitudReposicion estado) => switch (estado) {
  EstadoSolicitudReposicion.pendiente => AppBadgeEstilo.aviso(estado.nombre),
  EstadoSolicitudReposicion.preparada => AppBadgeEstilo.info(estado.nombre),
  EstadoSolicitudReposicion.servida => AppBadgeEstilo.ok(estado.nombre),
  EstadoSolicitudReposicion.rechazada => AppBadgeEstilo.error(estado.nombre),
  EstadoSolicitudReposicion.anulada => AppBadgeEstilo.neutro(estado.nombre),
};

/// Tarjeta de una solicitud propia: material, vehículo, unidades, estado y motivo del rechazo
class SolicitudReposicionTarjeta extends StatelessWidget {
  const SolicitudReposicionTarjeta({super.key, required this.solicitud, this.onAnular});

  final SolicitudReposicionEntity solicitud;

  /// Solo si sigue pendiente
  final VoidCallback? onAnular;

  @override
  Widget build(BuildContext context) {
    final SolicitudReposicionEntity s = solicitud;
    final String? rechazo = s.motivoRechazo;
    final String? nota = s.notaResolucion;
    final VoidCallback? anular = onAnular;
    return AppTarjeta(
      radio: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  (s.productoNombre ?? 'Material').toUpperCase(),
                  style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface),
                ),
              ),
              IntrinsicWidth(child: AppBadgeEstado(estilo: estiloSolicitudReposicion(s.estado))),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${s.cantidad} uds · ${s.matricula ?? ''} · ${s.causa.nombre}',
            style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
          ),
          Text(
            'Pedida el ${_fecha.format(s.createdAt)}',
            style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
          ),
          if (rechazo != null) ...<Widget>[
            const SizedBox(height: 6),
            Text('Motivo: $rechazo', style: AppTextStyles.caption.copyWith(color: AppColors.error)),
          ],
          if (nota != null) ...<Widget>[
            const SizedBox(height: 6),
            Text('Atendida: $nota', style: AppTextStyles.caption.copyWith(color: AppColors.success)),
          ],
          if (anular != null)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: anular,
                icon: const Icon(Icons.cancel_outlined, color: AppColors.error),
                label: Text('Anular', style: AppTextStyles.body.copyWith(color: AppColors.error)),
                style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
              ),
            ),
        ],
      ),
    );
  }
}
