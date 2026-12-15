import 'package:ambutrack_web/core/auth/enums/user_role.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_typography.dart';
import 'package:ambutrack_web/features/home/presentation/bloc/flota_material/flota_material_cubit.dart';
import 'package:ambutrack_web/features/home/presentation/bloc/flota_material/flota_material_state.dart';
import 'package:ambutrack_web/features/home/presentation/bloc/panel_operativo/panel_operativo_cubit.dart';
import 'package:ambutrack_web/features/home/presentation/bloc/panel_operativo/panel_operativo_state.dart';
import 'package:ambutrack_web/features/home/presentation/config/dashboard_card_config.dart';
import 'package:ambutrack_web/features/home/presentation/config/dashboard_flota_cards.dart';
import 'package:ambutrack_web/features/home/presentation/config/dashboard_role_config.dart';
import 'package:ambutrack_web/features/home/presentation/widgets/panel/panel_card.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Tarjeta del panel operativo con la ITS de la flota y las solicitudes de
/// reposición pendientes. Solo aparece si el rol tiene esas cards en
/// `DashboardRoleConfig` (p. ej. administración).
class FlotaMaterialCard extends StatelessWidget {
  const FlotaMaterialCard({required this.role, super.key});

  final UserRole role;

  @override
  Widget build(BuildContext context) {
    final Set<DashboardCardType> tipos = DashboardRoleConfig.cardsForRole(
      role,
    ).map((DashboardCardConfig c) => c.cardType).toSet();
    final bool its = tipos.contains(DashboardCardType.its);
    final bool solicitudes = tipos.contains(DashboardCardType.solicitudesReposicion);
    if (!its && !solicitudes) {
      return const SizedBox.shrink();
    }
    return BlocProvider<FlotaMaterialCubit>(
      create: (BuildContext _) => getIt<FlotaMaterialCubit>()..cargar(its: its, solicitudes: solicitudes),
      child: _FlotaMaterialContenido(its: its, solicitudes: solicitudes),
    );
  }
}

class _FlotaMaterialContenido extends StatelessWidget {
  const _FlotaMaterialContenido({required this.its, required this.solicitudes});

  final bool its;
  final bool solicitudes;

  @override
  Widget build(BuildContext context) {
    final FlotaMaterialState s = context.watch<FlotaMaterialCubit>().state;
    // "Actualizar" del panel operativo recarga también esta tarjeta
    return BlocListener<PanelOperativoCubit, PanelOperativoState>(
      listenWhen: (PanelOperativoState a, PanelOperativoState b) => !a.cargando && b.cargando,
      listener: (BuildContext context, PanelOperativoState _) =>
          context.read<FlotaMaterialCubit>().cargar(its: its, solicitudes: solicitudes),
      child: _FlotaMaterialTarjeta(estado: s, its: its, solicitudes: solicitudes),
    );
  }
}

class _FlotaMaterialTarjeta extends StatelessWidget {
  const _FlotaMaterialTarjeta({required this.estado, required this.its, required this.solicitudes});

  final FlotaMaterialState estado;
  final bool its;
  final bool solicitudes;

  @override
  Widget build(BuildContext context) {
    final FlotaMaterialState s = estado;
    return PanelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const PanelCardHeader(title: 'Flota sanitaria y material', subtitle: 'ITS y reposición de material'),
          const SizedBox(height: 12),
          if (its) _FilaIts(resumen: s.its, error: s.errorIts),
          if (solicitudes)
            _FilaEnlace(
              icon: DashboardFlotaCards.solicitudesReposicion.icon,
              color: AppColors.warning,
              titulo: 'Solicitudes de reposición',
              detalle: 'Pendientes de servir',
              valor: s.errorSolicitudes ? '—' : (s.solicitudesPendientes?.toString() ?? '…'),
              route: DashboardFlotaCards.solicitudesReposicion.route!,
            ),
        ],
      ),
    );
  }
}

class _FilaIts extends StatelessWidget {
  const _FilaIts({required this.resumen, required this.error});

  final ItsResumenDashboard? resumen;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final ItsResumenDashboard? r = resumen;
    return _FilaEnlace(
      icon: DashboardFlotaCards.its.icon,
      color: AppColors.error,
      titulo: 'ITS de la flota',
      detalle: r == null
          ? 'Caducadas o desfavorables y críticas (≤ 7 días)'
          : '${r.caducadas} caducadas · ${r.criticas} ≤ 7 días · ${r.proximas} ≤ 30 días · ${r.sinIts} sin ITS',
      valor: r?.urgentes.toString() ?? (error ? '—' : '…'),
      route: DashboardFlotaCards.its.route!,
    );
  }
}

/// Fila pulsable: icono, título, detalle y contador; navega a [route]
class _FilaEnlace extends StatelessWidget {
  const _FilaEnlace({
    required this.icon,
    required this.color,
    required this.titulo,
    required this.detalle,
    required this.valor,
    required this.route,
  });

  final IconData icon;
  final Color color;
  final String titulo;
  final String detalle;
  final String valor;
  final String route;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => context.go(route),
      borderRadius: BorderRadius.circular(10),
      hoverColor: AppColors.surfacePage,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          children: <Widget>[
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, size: 20, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(titulo, style: AppTypography.tableCell.copyWith(fontWeight: FontWeight.w500)),
                  Text(detalle, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppTypography.label),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(valor, style: AppTypography.sectionTitle.copyWith(color: color)),
          ],
        ),
      ),
    );
  }
}
