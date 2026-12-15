import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import 'jp_comunes.dart';
import 'jp_elementos.dart';
import 'jp_formato.dart';
import 'jp_solicitud_extras.dart';

/// Tarjeta de una solicitud de vacaciones/ausencia con sus acciones
class JpSolicitudCard extends StatelessWidget {
  const JpSolicitudCard({super.key, required this.solicitud, this.procesando = false, this.onAprobar, this.onRechazar});

  final SolicitudPersonalEntity solicitud;
  final bool procesando;

  /// null = sin botones (solicitudes ya resueltas)
  final VoidCallback? onAprobar;
  final VoidCallback? onRechazar;

  @override
  Widget build(BuildContext context) {
    final SolicitudPersonalEntity s = solicitud;
    final List<String> notas = <String>[?s.motivo, ?s.observaciones];
    return AppTarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _Cabecera(solicitud: s),
          const SizedBox(height: 12),
          _Datos(solicitud: s),
          for (final String n in notas) ...<Widget>[
            const SizedBox(height: 8),
            Text(n, style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurface)),
          ],
          if (s.avisoCobertura != null) ...<Widget>[
            const SizedBox(height: 12),
            JpAvisoCobertura(texto: s.avisoCobertura!),
          ],
          if (s.tieneDocumento) ...<Widget>[
            const SizedBox(height: 12),
            JpJustificanteBoton(referencia: s.documentoRef),
          ],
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
    final bool vacaciones = s.tipo == TipoSolicitudPersonal.vacaciones;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                '${JpFormato.mayus(s.personalNombre)}${s.esPropia ? ' (TÚ)' : ''}',
                style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface),
              ),
              if (s.categoria != null)
                Text(s.categoria!, style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted)),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 160),
              child: JpChip.tono(s.motivoNombre, vacaciones ? AppColors.info : AppColors.warning),
            ),
            if (s.estado != EstadoSolicitudPersonal.pendiente) ...<Widget>[
              const SizedBox(height: 4),
              JpChipSolicitud(estado: s.estado),
            ],
          ],
        ),
      ],
    );
  }
}

class _Datos extends StatelessWidget {
  const _Datos({required this.solicitud});

  final SolicitudPersonalEntity solicitud;

  @override
  Widget build(BuildContext context) {
    final SolicitudPersonalEntity s = solicitud;
    final bool unDia = DateUtils.isSameDay(s.fechaInicio.toLocal(), s.fechaFin.toLocal());
    final int? dias = s.dias;
    final DateTime? solicitada = s.solicitadaAt;
    final int? saldo = s.saldoDisponible;
    return JpCajaDatos(
      child: Row(
        children: <Widget>[
          Expanded(
            child: JpDato(etiqueta: unDia ? 'Fecha' : 'Fechas', valor: JpFormato.rangoCorto(s.fechaInicio, s.fechaFin)),
          ),
          Expanded(
            child: JpDato(etiqueta: 'Cómputo', valor: dias == null ? '—' : '$dias ${dias == 1 ? 'día' : 'días'}'),
          ),
          Expanded(
            child: saldo != null
                ? JpDato(
                    etiqueta: 'Saldo año',
                    valor: '$saldo ${saldo.abs() == 1 ? 'día' : 'días'}',
                    colorValor: saldo < 0 ? AppColors.error : AppColors.primary,
                  )
                : JpDato(
                    etiqueta: 'Solicitada',
                    valor: solicitada == null ? '—' : JpFormato.diaMes(solicitada),
                    colorValor: AppColors.primary,
                  ),
          ),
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
    final RoundedRectangleBorder forma = RoundedRectangleBorder(borderRadius: BorderRadius.circular(8));
    return Row(
      children: <Widget>[
        Expanded(
          child: OutlinedButton(
            onPressed: procesando ? null : onRechazar,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.onSurface,
              backgroundColor: AppColors.surface,
              side: const BorderSide(color: AppColors.outline),
              minimumSize: const Size.fromHeight(48),
              shape: forma,
            ),
            child: const Text('Rechazar'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: FilledButton(
            onPressed: procesando ? null : onAprobar,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.success,
              minimumSize: const Size.fromHeight(48),
              shape: forma,
            ),
            child: const Text('Aprobar'),
          ),
        ),
      ],
    );
  }
}
