import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/jornada_avisos.dart';
import 'package:material_ui/material_ui.dart';

/// Formatos y colores de la jornada del conductor
abstract final class JornadaFormat {
  static String hhmm(DateTime? d) {
    final DateTime? l = d?.toLocal();
    return l == null ? '--:--' : '${l.hour.toString().padLeft(2, '0')}:${l.minute.toString().padLeft(2, '0')}';
  }

  /// 250 min → "4h 10m"
  static String duracion(Duration? d) {
    if (d == null) {
      return '—';
    }
    final int h = d.inHours;
    final int m = d.inMinutes % 60;
    if (h == 0) {
      return '${m}m';
    }
    return m == 0 ? '${h}h' : '${h}h ${m}m';
  }

  static String estado(String? estado) => switch (estado) {
    'pendiente' => 'Pendiente',
    'asignado' => 'Asignado',
    'enviado' => 'Enviado',
    'recibido_conductor' => 'Recibido',
    'en_origen' => 'En origen',
    'saliendo_origen' => 'Saliendo de origen',
    'en_transito' => 'En tránsito',
    'en_destino' => 'En destino',
    'finalizado' => 'Finalizado',
    'cancelado' => 'Cancelado',
    'no_realizado' => 'No realizado',
    'anulado' => 'Anulado',
    'suspendido' => 'Suspendido',
    _ => (estado ?? 'Sin estado'),
  };

  static Color colorEstado(String? estado) => switch (estado) {
    'finalizado' || 'en_destino' => AppColors.success,
    'recibido_conductor' || 'en_origen' || 'saliendo_origen' || 'en_transito' => AppColors.secondary,
    'enviado' || 'asignado' => AppColors.primary,
    'cancelado' || 'no_realizado' || 'anulado' || 'suspendido' => AppColors.error,
    _ => AppColors.gray500,
  };

  static IconData iconoEstado(String? estado) => switch (estado) {
    'finalizado' => Icons.check_circle,
    'en_destino' => Icons.flag_circle,
    'recibido_conductor' || 'en_origen' || 'saliendo_origen' || 'en_transito' => Icons.local_shipping,
    'cancelado' || 'no_realizado' || 'anulado' || 'suspendido' => Icons.cancel,
    _ => Icons.radio_button_unchecked,
  };

  static Color colorAviso(NivelAviso n) => switch (n) {
    NivelAviso.critico => AppColors.error,
    NivelAviso.aviso => AppColors.warning,
    NivelAviso.info => AppColors.info,
  };

  static IconData iconoAviso(NivelAviso n) => switch (n) {
    NivelAviso.critico => Icons.error_outline,
    NivelAviso.aviso => Icons.warning_amber_rounded,
    NivelAviso.info => Icons.info_outline,
  };

  /// Categoría de `tpersonal` legible
  static String categoria(String? c) => switch (c) {
    null || '' => '',
    'tes' || 'TES' => 'TES',
    'conductor' => 'Conductor',
    'jefe_trafico' => 'Jefe de tráfico',
    'coordinador' => 'Coordinador',
    _ => c[0].toUpperCase() + c.substring(1).replaceAll('_', ' '),
  };
}

/// Título de sección del diálogo
class JornadaSeccionTitulo extends StatelessWidget {
  const JornadaSeccionTitulo({required this.texto, this.icono, this.trailing, super.key});

  final String texto;
  final IconData? icono;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: <Widget>[
          if (icono != null) ...<Widget>[
            Icon(icono, size: 15, color: AppColors.gray500),
            const SizedBox(width: 6),
          ],
          Expanded(
            child: Text(
              texto.toUpperCase(),
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
                color: AppColors.gray500,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Badge ajustado al texto (Row con mainAxisSize.min: no ocupa todo el ancho)
class JornadaBadge extends StatelessWidget {
  const JornadaBadge({required this.texto, required this.color, this.icono, super.key});

  final String texto;
  final Color color;
  final IconData? icono;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      widthFactor: 1,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (icono != null) ...<Widget>[
              Icon(icono, size: 13, color: color),
              const SizedBox(width: 4),
            ],
            Text(
              texto,
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: color),
            ),
          ],
        ),
      ),
    );
  }
}
