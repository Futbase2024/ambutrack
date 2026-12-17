import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import 'incidencia/incidencia_chips.dart';
import 'notificacion_tipo_visual.dart';
import 'notificaciones_agrupacion.dart';

const double _radioTarjeta = 12;

/// Tarjeta de una notificación (rediseño Stitch)
///
/// - No leída: fondo primario suave, icono relleno y punto azul.
/// - Leída: fondo blanco, icono tintado y mensaje en gris.
/// - Swipe-to-delete (Dismissible) - se puede deshabilitar con [showSwipeActions]
class NotificacionCard extends StatelessWidget {
  const NotificacionCard({
    required this.notificacion,
    required this.onTap,
    this.onDelete,
    this.onLongPress,
    this.showSwipeActions = true,
    super.key,
  });

  final NotificacionEntity notificacion;
  final VoidCallback onTap;
  final VoidCallback? onDelete;
  final VoidCallback? onLongPress;
  final bool showSwipeActions;

  @override
  Widget build(BuildContext context) {
    final bool noLeida = !notificacion.leida;
    final BorderRadius borde = BorderRadius.circular(_radioTarjeta);

    final Widget tarjeta = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borde,
        boxShadow: <BoxShadow>[
          BoxShadow(color: AppColors.onSurface.withValues(alpha: 0.04), blurRadius: 6, offset: const Offset(0, 1)),
        ],
      ),
      child: Material(
        color: noLeida ? AppColors.primarySoft : AppColors.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: borde,
          side: BorderSide(color: noLeida ? AppColors.primary.withValues(alpha: 0.2) : AppColors.outline),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _IconoNotificacion(notificacion: notificacion),
                const SizedBox(width: 14),
                Expanded(child: _ContenidoNotificacion(notificacion: notificacion)),
              ],
            ),
          ),
        ),
      ),
    );

    final VoidCallback? eliminar = onDelete;
    if (!showSwipeActions || eliminar == null) {
      return tarjeta;
    }

    return Dismissible(
      key: Key(notificacion.id),
      direction: DismissDirection.endToStart,
      background: const _FondoEliminar(),
      confirmDismiss: (_) => showProfessionalConfirmDialog(
        context,
        title: '¿Eliminar notificación?',
        message: '¿Estás seguro de que quieres eliminar esta notificación? Esta acción no se puede deshacer.',
        icon: Icons.warning_amber_rounded,
        iconColor: AppColors.warning,
        confirmLabel: 'Eliminar',
        cancelLabel: 'Cancelar',
      ),
      onDismissed: (_) => eliminar(),
      child: tarjeta,
    );
  }
}

/// Título + punto de no leída, mensaje (2 líneas), chips de incidencia y hora relativa
class _ContenidoNotificacion extends StatelessWidget {
  const _ContenidoNotificacion({required this.notificacion});

  final NotificacionEntity notificacion;

  bool get _esIncidencia =>
      notificacion.tipo == NotificacionTipo.incidenciaVehiculoReportada ||
      notificacion.tipo == NotificacionTipo.incidenciaVehiculoActualizada ||
      notificacion.tipo == NotificacionTipo.incidenciaVehiculoAsignada ||
      notificacion.tipo == NotificacionTipo.incidenciaVehiculoCritica ||
      notificacion.tipo == NotificacionTipo.incidenciaVehiculoSinAtender;

  @override
  Widget build(BuildContext context) {
    final bool noLeida = !notificacion.leida;
    final Color colorSecundario = noLeida ? AppColors.onPrimarySoft : AppColors.onSurfaceMuted;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: Text(
                notificacion.titulo,
                style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface),
              ),
            ),
            if (noLeida) const _PuntoNoLeida(),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          notificacion.mensaje,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w400, color: colorSecundario),
        ),
        if (_esIncidencia) ...<Widget>[
          const SizedBox(height: 8),
          IncidenciaNotificacionChips(notificacion: notificacion),
        ],
        const SizedBox(height: 4),
        Text(
          horaRelativaNotificacion(notificacion.createdAt),
          style: AppTextStyles.caption.copyWith(
            color: colorSecundario,
            fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

/// Punto azul de "no leída"
class _PuntoNoLeida extends StatelessWidget {
  const _PuntoNoLeida();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'No leída',
      child: Container(
        width: 10,
        height: 10,
        margin: const EdgeInsets.only(left: 8, top: 6),
        decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
      ),
    );
  }
}

/// Icono en círculo: relleno si no está leída, tintado si ya se leyó
class _IconoNotificacion extends StatelessWidget {
  const _IconoNotificacion({required this.notificacion});

  final NotificacionEntity notificacion;

  @override
  Widget build(BuildContext context) {
    final (IconData icon, Color color) = iconoYColorDeNotificacion(notificacion);
    final bool noLeida = !notificacion.leida;

    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: noLeida ? color : color.withValues(alpha: 0.12),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 20, color: noLeida ? Colors.white : color),
    );
  }
}

/// Fondo rojo con "Eliminar" al deslizar
class _FondoEliminar extends StatelessWidget {
  const _FondoEliminar();

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 24),
      decoration: BoxDecoration(
        color: AppColors.error,
        borderRadius: BorderRadius.circular(_radioTarjeta),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(Icons.delete_rounded, color: Colors.white, size: 22),
          const SizedBox(height: 2),
          Text('Eliminar', style: AppTextStyles.caption.copyWith(color: Colors.white)),
        ],
      ),
    );
  }
}
