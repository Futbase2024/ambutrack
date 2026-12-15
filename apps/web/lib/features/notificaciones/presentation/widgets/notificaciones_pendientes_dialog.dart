import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/features/notificaciones/presentation/bloc/notificacion_bloc.dart';
import 'package:ambutrack_web/features/notificaciones/presentation/bloc/notificacion_event.dart';
import 'package:ambutrack_web/features/notificaciones/presentation/widgets/notificacion_pendiente_card.dart';
import 'package:ambutrack_web/features/notificaciones/presentation/widgets/notificacion_tipo_config.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Muestra un diálogo con todas las notificaciones pendientes (no leídas).
///
/// - Pulsar una tarjeta: la marca como vista y navega a su pantalla
/// - "Visto": la marca como vista sin navegar
///
/// El BLoC y el router se capturan aquí porque el diálogo se abre en el
/// Navigator raíz, fuera del `BlocProvider<NotificacionBloc>` del layout.
Future<void> showNotificacionesPendientesDialog({
  required BuildContext context,
  required List<NotificacionEntity> notificaciones,
}) {
  final NotificacionBloc bloc = context.read<NotificacionBloc>();
  final GoRouter router = GoRouter.of(context);
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext dialogContext) => _NotificacionesPendientesContent(
      notificaciones: notificaciones,
      bloc: bloc,
      router: router,
    ),
  );
}

/// Contenido del diálogo de notificaciones pendientes
class _NotificacionesPendientesContent extends StatefulWidget {
  const _NotificacionesPendientesContent({
    required this.notificaciones,
    required this.bloc,
    required this.router,
  });

  final List<NotificacionEntity> notificaciones;
  final NotificacionBloc bloc;
  final GoRouter router;

  @override
  State<_NotificacionesPendientesContent> createState() =>
      _NotificacionesPendientesContentState();
}

class _NotificacionesPendientesContentState
    extends State<_NotificacionesPendientesContent> {
  late List<NotificacionEntity> _pendientes;

  @override
  void initState() {
    super.initState();
    _pendientes = List<NotificacionEntity>.from(widget.notificaciones);
  }

  void _marcarLeida(NotificacionEntity notificacion) {
    widget.bloc.add(NotificacionEvent.marcarComoLeida(notificacion.id));
  }

  void _marcarVisto(NotificacionEntity notificacion) {
    _marcarLeida(notificacion);
    setState(() {
      _pendientes.removeWhere((NotificacionEntity n) => n.id == notificacion.id);
    });
    if (_pendientes.isEmpty) {
      Navigator.of(context).pop();
    }
  }

  void _abrir(NotificacionEntity notificacion) {
    final String? routeName = getNotificacionTipoConfig(notificacion.tipo).routeName;
    if (routeName == null) {
      _marcarVisto(notificacion);
      return;
    }
    _marcarLeida(notificacion);
    Navigator.of(context).pop();
    widget.router.goNamed(routeName);
  }

  void _marcarTodoVisto() {
    _pendientes.forEach(_marcarLeida);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
      child: Container(
        width: 520,
        constraints: const BoxConstraints(maxHeight: 560),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
          color: Colors.white,
        ),
        child: Column(
          children: <Widget>[
            _PendientesHeader(cantidad: _pendientes.length),
            const Divider(height: 1, color: AppColors.gray200),
            Flexible(
              child: _PendientesLista(
                pendientes: _pendientes,
                onVisto: _marcarVisto,
                onAbrir: _abrir,
              ),
            ),
            if (_pendientes.isNotEmpty) ...<Widget>[
              const Divider(height: 1, color: AppColors.gray200),
              _PendientesFooter(onMarcarTodoVisto: _marcarTodoVisto),
            ],
          ],
        ),
      ),
    );
  }
}

/// Header del diálogo
class _PendientesHeader extends StatelessWidget {
  const _PendientesHeader({required this.cantidad});

  final int cantidad;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.paddingXl,
        AppSizes.paddingXl,
        AppSizes.paddingXl,
        AppSizes.padding,
      ),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppSizes.radiusLarge),
        ),
      ),
      child: Row(
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(AppSizes.paddingMedium),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.notifications_active_outlined,
              size: AppSizes.iconLarge,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: AppSizes.spacing),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  cantidad == 1
                      ? '1 notificación pendiente'
                      : '$cantidad notificaciones pendientes',
                  style: GoogleFonts.inter(
                    fontSize: AppSizes.fontMedium,
                    fontWeight: FontWeight.w700,
                    color: AppColors.gray900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Tienes avisos sin revisar',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: AppColors.gray600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Lista scrollable de notificaciones pendientes
class _PendientesLista extends StatelessWidget {
  const _PendientesLista({
    required this.pendientes,
    required this.onVisto,
    required this.onAbrir,
  });

  final List<NotificacionEntity> pendientes;
  final void Function(NotificacionEntity) onVisto;
  final void Function(NotificacionEntity) onAbrir;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      shrinkWrap: true,
      padding: const EdgeInsets.all(AppSizes.padding),
      itemCount: pendientes.length,
      itemBuilder: (BuildContext context, int index) {
        final NotificacionEntity notif = pendientes[index];
        return Padding(
          padding: EdgeInsets.only(
            bottom: index < pendientes.length - 1 ? AppSizes.spacing : 0,
          ),
          child: NotificacionPendienteCard(
            key: ValueKey<String>(notif.id),
            notificacion: notif,
            onVisto: () => onVisto(notif),
            onAbrir: () => onAbrir(notif),
          ),
        );
      },
    );
  }
}

/// Footer con botones Cerrar y Marcar todo visto
class _PendientesFooter extends StatelessWidget {
  const _PendientesFooter({required this.onMarcarTodoVisto});

  final VoidCallback onMarcarTodoVisto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.paddingXl,
        AppSizes.padding,
        AppSizes.paddingXl,
        AppSizes.paddingXl,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => Navigator.of(context).pop(),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.gray700,
                side: const BorderSide(color: AppColors.gray300),
                padding: const EdgeInsets.symmetric(vertical: AppSizes.padding),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                ),
              ),
              icon: const Icon(Icons.close, size: AppSizes.iconMedium),
              label: Text(
                'Cerrar',
                style: GoogleFonts.inter(
                  fontSize: AppSizes.fontSmall,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSizes.spacing),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: onMarcarTodoVisto,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: AppSizes.padding),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                ),
              ),
              icon: const Icon(Icons.done_all, size: AppSizes.iconMedium),
              label: Text(
                'Marcar todo visto',
                style: GoogleFonts.inter(
                  fontSize: AppSizes.fontSmall,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
