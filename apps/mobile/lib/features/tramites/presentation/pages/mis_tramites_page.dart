import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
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
import '../widgets/lista/tramite_item.dart';
import '../widgets/lista/tramites_lista.dart';

/// Historial de solicitudes (vacaciones y ausencias) con pestañas por estado
class MisTramitesPage extends StatefulWidget {
  const MisTramitesPage({super.key});

  @override
  State<MisTramitesPage> createState() => _MisTramitesPageState();
}

class _MisTramitesPageState extends State<MisTramitesPage> {
  @override
  void initState() {
    super.initState();
    // Si algún bloc no tiene la lista (p. ej. tras crear una solicitud), recargar
    if (context.read<VacacionesBloc>().state is! VacacionesLoaded ||
        context.read<AusenciasBloc>().state is! AusenciasLoaded) {
      _recargar();
    }
  }

  Future<void> _recargar() async {
    final AuthState authState = context.read<AuthBloc>().state;
    final String? id = authState is AuthAuthenticated ? authState.personal?.id : null;
    if (id == null) return;
    context.read<VacacionesBloc>().add(VacacionesLoadByPersonalRequested(id));
    context.read<AusenciasBloc>().add(AusenciasLoadByPersonalRequested(id));
  }

  @override
  Widget build(BuildContext context) {
    final VacacionesState vacaciones = context.watch<VacacionesBloc>().state;
    final AusenciasState ausencias = context.watch<AusenciasBloc>().state;
    final SaldosTramitesState saldos = context.watch<SaldosTramitesCubit>().state;
    final List<TramiteItem> todos = _items(vacaciones, ausencias, saldos.computoVacaciones);
    final String? error = switch ((vacaciones, ausencias)) {
      (VacacionesError(:final String message), _) => message,
      (_, AusenciasError(:final String message)) => message,
      _ => null,
    };
    final bool cargando = error == null && (vacaciones is! VacacionesLoaded || ausencias is! AusenciasLoaded);

    Widget lista(List<TramiteItem> items, String vacio) => TramitesLista(
      items: items,
      calendario: saldos.calendario,
      onRefresh: _recargar,
      textoVacio: vacio,
      cargando: cargando,
      error: error,
    );

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: Column(
          children: <Widget>[
            const AppCabecera(titulo: 'Mis trámites', inferior: _Pestanas()),
            Expanded(
              child: SafeArea(
                top: false,
                child: TabBarView(
                  children: <Widget>[
                    lista(todos, 'Cuando solicites vacaciones o una ausencia aparecerán aquí con su estado.'),
                    lista(todos.where((TramiteItem t) => t.pendiente).toList(), 'No tienes solicitudes pendientes.'),
                    lista(
                      todos.where((TramiteItem t) => !t.pendiente).toList(),
                      'Aún no tienes solicitudes resueltas.',
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Vacaciones + ausencias activas, de la más reciente a la más antigua
  static List<TramiteItem> _items(VacacionesState v, AusenciasState a, ComputoDias computoVacaciones) {
    final List<TramiteItem> items = <TramiteItem>[
      if (v is VacacionesLoaded)
        for (final VacacionesEntity x in v.vacaciones)
          if (x.activo) TramiteItem.vacacion(x, computo: computoVacaciones),
      if (a is AusenciasLoaded)
        for (final AusenciaEntity x in a.ausencias)
          if (x.activo) TramiteItem.ausencia(x, a.tiposAusencia),
    ];
    items.sort((TramiteItem x, TramiteItem y) => y.inicio.compareTo(x.inicio));
    return items;
  }
}

/// Pestañas Todas / Pendientes / Resueltas bajo el título
class _Pestanas extends StatelessWidget {
  const _Pestanas();

  @override
  Widget build(BuildContext context) {
    return TabBar(
      labelColor: AppColors.primary,
      unselectedLabelColor: AppColors.onSurfaceMuted,
      indicatorColor: AppColors.primary,
      indicatorWeight: 2,
      indicatorSize: TabBarIndicatorSize.tab,
      dividerColor: Colors.transparent,
      labelStyle: AppTextStyles.caption.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
      unselectedLabelStyle: AppTextStyles.caption.copyWith(fontSize: 14, fontWeight: FontWeight.w500),
      tabs: const <Widget>[
        Tab(height: 48, text: 'Todas'),
        Tab(height: 48, text: 'Pendientes'),
        Tab(height: 48, text: 'Resueltas'),
      ],
    );
  }
}
