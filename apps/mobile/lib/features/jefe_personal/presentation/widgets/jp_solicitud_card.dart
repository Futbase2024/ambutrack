import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import 'jp_formato.dart';

/// Tarjeta de una solicitud de vacaciones/ausencia con sus acciones
class JpSolicitudCard extends StatelessWidget {
  const JpSolicitudCard({
    super.key,
    required this.solicitud,
    this.procesando = false,
    this.onAprobar,
    this.onRechazar,
  });

  final SolicitudPersonalEntity solicitud;
  final bool procesando;

  /// null = sin botones (solicitudes ya resueltas)
  final VoidCallback? onAprobar;
  final VoidCallback? onRechazar;

  @override
  Widget build(BuildContext context) {
    final SolicitudPersonalEntity s = solicitud;
    return AppTarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _Cabecera(solicitud: s),
          const SizedBox(height: 8),
          _Linea(icono: Icons.event_outlined, texto: JpFormato.rango(s.fechaInicio, s.fechaFin)),
          if (s.dias != null) _Linea(icono: Icons.timelapse_rounded, texto: '${s.dias} días computables'),
          if (s.motivo != null) _Linea(icono: Icons.notes_rounded, texto: s.motivo!),
          if (s.observaciones != null) _Linea(icono: Icons.comment_outlined, texto: s.observaciones!),
          if (s.tieneDocumento) const _Linea(icono: Icons.attach_file_rounded, texto: 'Justificante adjunto'),
          if (onAprobar != null && onRechazar != null) ...<Widget>[
            const SizedBox(height: 12),
            _Botones(procesando: procesando, onAprobar: onAprobar!, onRechazar: onRechazar!),
          ],
        ],
      ),
    );
  }
}

class _Cabecera extends StatelessWidget {
  const _Cabecera({required this.solicitud});

  final SolicitudPersonalEntity solicitud;

  @override
  Widget build(BuildContext context) {
    final SolicitudPersonalEntity s = solicitud;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(JpFormato.mayus(s.personalNombre),
                  style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface)),
              Text(
                <String?>[s.motivoNombre, s.categoria].whereType<String>().join(' · '),
                style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
              ),
            ],
          ),
        ),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          alignment: WrapAlignment.end,
          children: <Widget>[
            if (s.esPropia) AppBadgeEstado(estilo: AppBadgeEstilo.neutro('Tuya')),
            AppBadgeEstado(estilo: JpFormato.badgeSolicitud(s.estado)),
          ],
        ),
      ],
    );
  }
}

class _Linea extends StatelessWidget {
  const _Linea({required this.icono, required this.texto});

  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icono, size: 16, color: AppColors.onSurfaceMuted),
          const SizedBox(width: 8),
          Expanded(child: Text(texto, style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurface))),
        ],
      ),
    );
  }
}

class _Botones extends StatelessWidget {
  const _Botones({required this.procesando, required this.onAprobar, required this.onRechazar});

  final bool procesando;
  final VoidCallback onAprobar;
  final VoidCallback onRechazar;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: OutlinedButton.icon(
            onPressed: procesando ? null : onRechazar,
            icon: const Icon(Icons.close_rounded),
            label: const Text('Rechazar'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.error,
              side: const BorderSide(color: AppColors.error),
              minimumSize: const Size.fromHeight(48),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: FilledButton.icon(
            onPressed: procesando ? null : onAprobar,
            icon: const Icon(Icons.check_rounded),
            label: const Text('Aprobar'),
            style: FilledButton.styleFrom(backgroundColor: AppColors.success, minimumSize: const Size.fromHeight(48)),
          ),
        ),
      ],
    );
  }
}
