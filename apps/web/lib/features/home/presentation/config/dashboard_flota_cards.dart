import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/home/presentation/config/dashboard_card_config.dart';
import 'package:material_ui/material_ui.dart';

/// Cards del dashboard de flota sanitaria y material (ITS, solicitudes de
/// reposición) y de los roles que las usan: jefe de mantenimiento y
/// responsable de farmacia. Separado de `DashboardRoleConfig` por tamaño.
class DashboardFlotaCards {
  const DashboardFlotaCards._();

  // ─── Cards compartidas ────────────────────────────────────────────

  /// ITS: vehículos caducados/desfavorables + críticos (≤ 7 días)
  static const DashboardCardConfig its = DashboardCardConfig(
    cardType: DashboardCardType.its,
    title: 'ITS',
    icon: Icons.health_and_safety_outlined,
    accentColor: AppColors.error,
    subtitle: 'caducadas o críticas',
    hasDetalles: true,
    route: '/flota/its',
  );

  /// Solicitudes de reposición de material pendientes de servir
  static const DashboardCardConfig solicitudesReposicion = DashboardCardConfig(
    cardType: DashboardCardType.solicitudesReposicion,
    title: 'Solicitudes',
    icon: Icons.move_to_inbox_outlined,
    accentColor: AppColors.warning,
    subtitle: 'reposición pendiente',
    route: '/almacen/solicitudes',
  );

  // ─── Cards: Jefe de Mantenimiento (6 cards) ───────────────────────

  static const List<DashboardCardConfig> jefeMantenimiento = <DashboardCardConfig>[
    DashboardCardConfig(
      cardType: DashboardCardType.vehiculos,
      title: 'Vehículos',
      icon: Icons.local_shipping_outlined,
      accentColor: AppColors.secondary,
      route: '/vehiculos',
    ),
    DashboardCardConfig(
      cardType: DashboardCardType.mantenimiento,
      title: 'Mantenimiento',
      icon: Icons.build_outlined,
      accentColor: AppColors.warning,
      hasDetalles: true,
      route: '/flota/mantenimiento-preventivo',
      addRoute: '/flota/mantenimiento-preventivo',
    ),
    DashboardCardConfig(
      cardType: DashboardCardType.itvPendientes,
      title: 'ITV',
      icon: Icons.assignment_outlined,
      accentColor: AppColors.error,
      subtitle: 'próximas',
      route: '/flota/itv-revisiones',
    ),
    its,
    DashboardCardConfig(
      cardType: DashboardCardType.ordenesAbiertas,
      title: 'Órdenes',
      icon: Icons.receipt_long_outlined,
      accentColor: AppColors.info,
      subtitle: 'abiertas',
      route: '/taller/ordenes-reparacion',
    ),
    DashboardCardConfig(
      cardType: DashboardCardType.alertasTaller,
      title: 'Alertas',
      icon: Icons.notifications_active_outlined,
      accentColor: AppColors.error,
      route: '/taller/alertas-mantenimiento',
    ),
  ];

  // ─── Cards: Responsable de Farmacia y Material (4 cards) ──────────

  static const List<DashboardCardConfig> responsableFarmacia = <DashboardCardConfig>[
    DashboardCardConfig(
      cardType: DashboardCardType.almacen,
      title: 'Almacén',
      icon: Icons.warehouse_outlined,
      accentColor: AppColors.formacion,
      route: '/almacen/dashboard',
    ),
    solicitudesReposicion,
    its,
    DashboardCardConfig(
      cardType: DashboardCardType.vehiculos,
      title: 'Vehículos',
      icon: Icons.local_shipping_outlined,
      accentColor: AppColors.secondary,
      route: '/vehiculos',
    ),
  ];
}
