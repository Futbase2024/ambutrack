import 'package:ambutrack_web/core/auth/enums/user_role.dart';
import 'package:ambutrack_web/core/auth/services/role_service.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/loading/app_loading_indicator.dart';
import 'package:ambutrack_web/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:ambutrack_web/features/auth/presentation/bloc/auth_state.dart' as app_auth;
import 'package:ambutrack_web/features/home/presentation/bloc/home_bloc.dart';
import 'package:ambutrack_web/features/home/presentation/bloc/home_event.dart';
import 'package:ambutrack_web/features/home/presentation/bloc/home_state.dart';
import 'package:ambutrack_web/features/home/presentation/config/dashboard_card_config.dart';
import 'package:ambutrack_web/features/home/presentation/config/dashboard_role_config.dart';
import 'package:ambutrack_web/features/home/presentation/widgets/inicio/inicio_layout.dart';
import 'package:ambutrack_web/features/home/presentation/widgets/panel/flota_material_card.dart';
import 'package:ambutrack_web/features/home/presentation/widgets/panel/panel_operativo_view.dart';
import 'package:ambutrack_web/features/home/presentation/widgets/role_dashboard_charts.dart';
import 'package:ambutrack_web/features/home/presentation/widgets/role_stats_section.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Página principal de EmerTrack — Dashboard por rol.
///
/// Los roles que gestionan servicios ven el panel de control operativo;
/// el resto, sus tarjetas y gráficas por rol. Los popups de agenda y
/// mantenimiento solo se muestran si el rol tiene esas cards.
class HomePageV2 extends StatelessWidget {
  const HomePageV2({super.key});

  @override
  Widget build(BuildContext context) {
    final UserRole role = _getCurrentRole(context);
    final bool gestionaServicios = DashboardRoleConfig.cardsForRole(role)
        .any((DashboardCardConfig c) => c.cardType == DashboardCardType.servicios);
    return BlocProvider<HomeBloc>(
      create: (BuildContext context) => getIt<HomeBloc>()..add(HomeStarted(soloAvisos: gestionaServicios)),
      child: SafeArea(
        child: Scaffold(
          backgroundColor: AppColors.surfacePage,
          body: gestionaServicios ? _PanelOperativo(role: role) : _DashboardPorRol(role: role),
        ),
      ),
    );
  }

  UserRole _getCurrentRole(BuildContext context) {
    final app_auth.AuthState authState = context.read<AuthBloc>().state;
    if (authState is app_auth.AuthAuthenticated) {
      return getIt<RoleService>().getRolDashboardSync();
    }
    return UserRole.operador;
  }
}

/// Panel operativo: no espera al HomeBloc; este solo alimenta los popups
class _PanelOperativo extends StatelessWidget {
  const _PanelOperativo({required this.role});

  final UserRole role;

  @override
  Widget build(BuildContext context) {
    return PanelOperativoView(
      onActualizar: () => context.read<HomeBloc>().add(const HomeRefreshed()),
      extra: FlotaMaterialCard(role: role),
      avisos: BlocBuilder<HomeBloc, HomeState>(
        buildWhen: (HomeState a, HomeState b) => a.runtimeType != b.runtimeType,
        builder: (BuildContext context, HomeState state) =>
            state is HomeLoaded ? RoleStatsSection(role: role, soloAvisos: true) : const SizedBox.shrink(),
      ),
    );
  }
}

/// Dashboard por rol (tarjetas KPI + gráficas) para los roles sin servicios
class _DashboardPorRol extends StatelessWidget {
  const _DashboardPorRol({required this.role});

  final UserRole role;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HomeBloc, HomeState>(
      builder: (BuildContext context, HomeState state) {
        if (state is HomeError) {
          return _ErrorView(
            message: state.message,
            onRetry: () => context.read<HomeBloc>().add(const HomeStarted()),
          );
        }
        if (state is! HomeLoaded) {
          return const Center(child: AppLoadingIndicator(message: 'Cargando dashboard...', size: 100));
        }
        final bool hasCharts = DashboardRoleConfig.chartsForRole(role).isNotEmpty;
        return InicioLayout(
          indicadores: RoleStatsSection(role: role),
          onRefresh: () => context.read<HomeBloc>().add(const HomeRefreshed()),
          graficas: hasCharts ? _RoleChartsSection(role: role) : null,
        );
      },
    );
  }
}

/// Sección de gráficas filtrada por rol.
class _RoleChartsSection extends StatelessWidget {
  const _RoleChartsSection({required this.role});

  final UserRole role;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HomeBloc, HomeState>(
      builder: (BuildContext context, HomeState state) {
        if (state is! HomeLoaded) {
          return const SizedBox.shrink();
        }
        return RoleDashboardCharts(role: role, homeState: state);
      },
    );
  }
}

/// Vista de error con botón de reintentar.
class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          const Icon(Icons.error_outline, size: 64, color: AppColors.error),
          const SizedBox(height: 16),
          const Text(
            'Error al cargar datos',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.gray900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: const TextStyle(fontSize: 14, color: AppColors.gray600),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton(onPressed: onRetry, child: const Text('Reintentar')),
        ],
      ),
    );
  }
}
