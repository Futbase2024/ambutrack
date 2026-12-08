import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../bloc/ausencias_bloc.dart';
import '../bloc/ausencias_event.dart';
import '../bloc/ausencias_state.dart';
import '../bloc/vacaciones_bloc.dart';
import '../bloc/vacaciones_event.dart';
import '../bloc/vacaciones_state.dart';
import '../cubit/saldos_tramites_cubit.dart';
import '../widgets/hub/tramites_accesos.dart';
import '../widgets/hub/vacaciones_anillo_card.dart';
import 'mis_tramites_page.dart';
import 'solicitar_ausencia_page.dart';
import 'solicitar_vacaciones_page.dart';

/// Pestaña Trámites: saldo de vacaciones, nuevas solicitudes y acceso al historial
class TramitesPage extends StatelessWidget {
  const TramitesPage({super.key});

  static const String routeName = '/tramites';

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: <BlocProvider<dynamic>>[
        BlocProvider<VacacionesBloc>(create: (_) => getIt<VacacionesBloc>()),
        BlocProvider<AusenciasBloc>(create: (_) => getIt<AusenciasBloc>()),
        BlocProvider<SaldosTramitesCubit>(create: (_) => getIt<SaldosTramitesCubit>()),
      ],
      child: const _TramitesView(),
    );
  }
}

class _TramitesView extends StatefulWidget {
  const _TramitesView();

  @override
  State<_TramitesView> createState() => _TramitesViewState();
}

class _TramitesViewState extends State<_TramitesView> {
  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final AuthState authState = context.read<AuthBloc>().state;
    final String? personalId = authState is AuthAuthenticated ? authState.personal?.id : null;
    if (personalId == null) return;
    context.read<VacacionesBloc>().add(VacacionesLoadByPersonalRequested(personalId));
    context.read<AusenciasBloc>()
      ..add(AusenciasLoadByPersonalRequested(personalId))
      ..add(const TiposAusenciaLoadRequested());
    await context.read<SaldosTramitesCubit>().cargar();
  }

  /// Abre una subpantalla compartiendo los blocs y recarga al volver
  Future<void> _abrir(Widget pagina) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MultiBlocProvider(
          providers: <BlocProvider<dynamic>>[
            BlocProvider<VacacionesBloc>.value(value: context.read<VacacionesBloc>()),
            BlocProvider<AusenciasBloc>.value(value: context.read<AusenciasBloc>()),
            BlocProvider<SaldosTramitesCubit>.value(value: context.read<SaldosTramitesCubit>()),
          ],
          child: pagina,
        ),
      ),
    );
    if (mounted) await _cargar();
  }

  @override
  Widget build(BuildContext context) {
    final SaldosTramitesState saldos = context.watch<SaldosTramitesCubit>().state;
    final VacacionesState vacaciones = context.watch<VacacionesBloc>().state;
    final AusenciasState ausencias = context.watch<AusenciasBloc>().state;
    final int pendientes = (vacaciones is VacacionesLoaded ? vacaciones.pendientes.length : 0) +
        (ausencias is AusenciasLoaded ? ausencias.pendientes.length : 0);

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: <Widget>[
          const AppCabecera(titulo: 'Trámites', mostrarAtras: false),
          Expanded(
            child: SafeArea(
              top: false,
              child: RefreshIndicator(
                color: AppColors.primary,
                onRefresh: _cargar,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  children: <Widget>[
                    VacacionesAnilloCard(state: saldos),
                    const SizedBox(height: 16),
                    TramiteBotonGrande(
                      texto: 'Solicitar vacaciones',
                      icono: Icons.beach_access_outlined,
                      color: AppColors.primary,
                      onPressed: () => _abrir(const SolicitarVacacionesPage()),
                    ),
                    const SizedBox(height: 12),
                    TramiteBotonGrande(
                      texto: 'Solicitar ausencia',
                      icono: Icons.event_busy_outlined,
                      color: AppColors.secondary,
                      onPressed: () => _abrir(const SolicitarAusenciaPage()),
                    ),
                    const SizedBox(height: 16),
                    MisTramitesAcceso(
                      pendientes: pendientes,
                      onTap: () => _abrir(const MisTramitesPage()),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
