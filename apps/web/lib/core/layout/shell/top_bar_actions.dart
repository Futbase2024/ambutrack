import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_typography.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/features/alertas_caducidad/presentation/bloc/alertas_caducidad_bloc.dart';
import 'package:ambutrack_web/features/alertas_caducidad/presentation/bloc/alertas_caducidad_state.dart';
import 'package:ambutrack_web/features/alertas_caducidad/presentation/widgets/alertas_criticas_dialog.dart';
import 'package:ambutrack_web/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:ambutrack_web/features/auth/presentation/bloc/auth_state.dart';
import 'package:ambutrack_web/features/notificaciones/presentation/bloc/notificacion_bloc.dart';
import 'package:ambutrack_web/features/notificaciones/presentation/bloc/notificacion_state.dart';
import 'package:ambutrack_web/features/notificaciones/presentation/widgets/notificaciones_panel.dart';
import 'package:ambutrack_web/features/vehiculos/presentation/bloc/stock_equipamiento/stock_equipamiento_bloc.dart';
import 'package:ambutrack_web/features/vehiculos/presentation/bloc/stock_equipamiento/stock_equipamiento_event.dart';
import 'package:ambutrack_web/features/vehiculos/presentation/bloc/stock_equipamiento/stock_equipamiento_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Botón de la barra superior: 40x40, borde de 1 px y contador opcional
class TopBarIconButton extends StatelessWidget {
  const TopBarIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.color = AppColors.onSurfaceMuted,
    this.badge,
    this.badgeColor = AppColors.emergency,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color color;
  final int? badge;
  final Color badgeColor;

  @override
  Widget build(BuildContext context) {
    final int? n = badge;
    return Tooltip(
      message: tooltip,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Material(
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
              side: const BorderSide(color: AppColors.outline),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              hoverColor: AppColors.surfaceSubtle,
              child: SizedBox(width: 40, height: 40, child: Icon(icon, size: 20, color: color)),
            ),
          ),
          if (n != null && n > 0)
            Positioned(
              top: -4,
              right: -4,
              child: IgnorePointer(
                child: Container(
                  height: 20,
                  constraints: const BoxConstraints(minWidth: 20),
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: badgeColor, borderRadius: BorderRadius.circular(999)),
                  child: Text(
                    n > 99 ? '99+' : '$n',
                    style: AppTypography.label.copyWith(color: Colors.white, height: 1),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Alertas críticas de caducidad (ITV, seguros, carnés, material)
class TopBarAlertasCaducidad extends StatelessWidget {
  const TopBarAlertasCaducidad({super.key});

  void _abrir(BuildContext context, List<AlertaCaducidadEntity> criticas) {
    if (criticas.isEmpty) {
      showResultDialog(
        context: context,
        title: 'Sin alertas críticas',
        message: 'No hay caducidades críticas pendientes de revisar.',
        type: ResultType.success,
      );
      return;
    }
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext _) => AlertasCriticasDialog(alertas: criticas),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AlertasCaducidadBloc, AlertasCaducidadState>(
      builder: (BuildContext context, AlertasCaducidadState state) {
        final List<AlertaCaducidadEntity> criticas = state.maybeWhen(
          loaded: (List<AlertaCaducidadEntity> a, _, _, _, _) =>
              a.where((AlertaCaducidadEntity x) => x.esCritica == true).toList(),
          orElse: () => const <AlertaCaducidadEntity>[],
        );
        return TopBarIconButton(
          icon: Icons.event_busy_rounded,
          color: AppColors.warning,
          tooltip: 'Alertas de caducidad: ${criticas.length} críticas',
          badge: criticas.length,
          badgeColor: AppColors.warning,
          onTap: () => _abrir(context, criticas),
        );
      },
    );
  }
}

/// Notificaciones sin leer (abre el panel desplegable)
class TopBarNotificaciones extends StatelessWidget {
  const TopBarNotificaciones({super.key});

  void _abrirPanel(BuildContext context) {
    final RenderBox box = context.findRenderObject()! as RenderBox;
    final Offset pos = box.localToGlobal(Offset.zero);
    final NotificacionBloc notifBloc = context.read<NotificacionBloc>();
    final StockEquipamientoBloc stockBloc = context.read<StockEquipamientoBloc>();
    // Stock de la flota bajo demanda: solo la primera vez (o tras un error)
    if (stockBloc.state is StockEquipamientoInitial || stockBloc.state is StockEquipamientoError) {
      stockBloc.add(const StockEquipamientoLoadRequested());
    }
    showDialog<void>(
      context: context,
      barrierColor: Colors.transparent,
      builder: (BuildContext ctx) => Stack(
        children: <Widget>[
          Positioned(
            left: pos.dx - 380 + box.size.width,
            top: pos.dy + box.size.height + 8,
            child: Material(
              elevation: 12,
              borderRadius: BorderRadius.circular(12),
              clipBehavior: Clip.antiAlias,
              child: SizedBox(
                width: 380,
                height: 500,
                child: MultiBlocProvider(
                  providers: <BlocProvider<dynamic>>[
                    BlocProvider<NotificacionBloc>.value(value: notifBloc),
                    BlocProvider<StockEquipamientoBloc>.value(value: stockBloc),
                  ],
                  child: const NotificacionesPanel(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // MainLayout solo provee NotificacionBloc con sesión autenticada
    // (al arrancar o tras cerrar sesión no existe todavía)
    final bool autenticado = context.select<AuthBloc, bool>((AuthBloc bloc) => bloc.state is AuthAuthenticated);
    if (!autenticado) {
      return TopBarIconButton(icon: Icons.notifications_none_rounded, tooltip: 'Notificaciones', onTap: () {});
    }
    return BlocBuilder<NotificacionBloc, NotificacionState>(
      builder: (BuildContext context, NotificacionState notif) {
        final int noLeidas = notif.whenOrNull(loaded: (List<NotificacionEntity> _, int c) => c) ?? 0;
        return Builder(
          builder: (BuildContext btnContext) => TopBarIconButton(
            icon: Icons.notifications_none_rounded,
            tooltip: 'Notificaciones: $noLeidas sin leer',
            badge: noLeidas,
            onTap: () => _abrirPanel(btnContext),
          ),
        );
      },
    );
  }
}
