import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/auth/enums/user_role.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/features/agenda_pendientes/presentation/bloc/agenda_pendiente_bloc.dart';
import 'package:ambutrack_web/features/agenda_pendientes/presentation/bloc/agenda_pendiente_event.dart';
import 'package:ambutrack_web/features/agenda_pendientes/presentation/bloc/agenda_pendiente_state.dart';
import 'package:ambutrack_web/features/agenda_pendientes/presentation/widgets/agenda_pendientes_popup_dialog.dart';
import 'package:ambutrack_web/features/auth/data/mappers/user_mapper.dart';
import 'package:ambutrack_web/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:ambutrack_web/features/auth/presentation/bloc/auth_state.dart' as app_auth;
import 'package:ambutrack_web/features/home/presentation/bloc/flota_material/flota_material_cubit.dart';
import 'package:ambutrack_web/features/home/presentation/bloc/flota_material/flota_material_state.dart';
import 'package:ambutrack_web/features/home/presentation/bloc/home_bloc.dart';
import 'package:ambutrack_web/features/home/presentation/bloc/home_state.dart';
import 'package:ambutrack_web/features/home/presentation/bloc/tecnicos_en_turno/tecnicos_en_turno_bloc.dart';
import 'package:ambutrack_web/features/home/presentation/bloc/tecnicos_en_turno/tecnicos_en_turno_event.dart';
import 'package:ambutrack_web/features/home/presentation/bloc/tecnicos_en_turno/tecnicos_en_turno_state.dart';
import 'package:ambutrack_web/features/home/presentation/config/dashboard_card_config.dart';
import 'package:ambutrack_web/features/home/presentation/config/dashboard_role_config.dart';
import 'package:ambutrack_web/features/home/presentation/widgets/role_dashboard_builder.dart';
import 'package:ambutrack_web/features/mantenimiento/presentation/widgets/mantenimientos_proximos_dialog.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Sección de tarjetas KPI con popups de agenda y mantenimiento.
///
/// Solo muestra el popup de agenda si el rol tiene la card
/// `DashboardCardType.agendaPendientes`, y el de mantenimiento
/// si tiene `DashboardCardType.mantenimiento`.
class RoleStatsSection extends StatelessWidget {
  const RoleStatsSection({required this.role, this.soloAvisos = false, super.key});

  final UserRole role;

  /// Solo gestiona los popups (sin tarjetas): lo usa el panel operativo
  final bool soloAvisos;

  @override
  Widget build(BuildContext context) {
    final bool verTecnicos = !soloAvisos &&
        DashboardRoleConfig.cardsForRole(role)
        .any((DashboardCardConfig c) => c.cardType == DashboardCardType.tecnicosEnTurno);
    final Set<DashboardCardType> tipos = soloAvisos
        ? const <DashboardCardType>{}
        : DashboardRoleConfig.cardsForRole(role).map((DashboardCardConfig c) => c.cardType).toSet();
    return MultiBlocProvider(
      providers: <BlocProvider<dynamic>>[
        // ITS y solicitudes de reposición: solo si el rol tiene esas cards
        BlocProvider<FlotaMaterialCubit>(
          create: (BuildContext _) => getIt<FlotaMaterialCubit>()
            ..cargar(
              its: tipos.contains(DashboardCardType.its),
              solicitudes: tipos.contains(DashboardCardType.solicitudesReposicion),
            ),
        ),
        BlocProvider<AgendaPendienteBloc>(
          create: (BuildContext context) => getIt<AgendaPendienteBloc>()
            ..add(AgendaPendienteLoadHoyRequested(
              empresaId: _getEmpresaId(context),
            )),
        ),
        // Solo consulta turnos/fichajes si el rol tiene la card
        BlocProvider<TecnicosEnTurnoBloc>(
          create: (BuildContext context) {
            final TecnicosEnTurnoBloc bloc = getIt<TecnicosEnTurnoBloc>();
            return verTecnicos ? (bloc..add(const TecnicosEnTurnoStarted())) : bloc;
          },
        ),
      ],
      child: _RoleStatsWithPopups(role: role, soloAvisos: soloAvisos),
    );
  }

  String _getEmpresaId(BuildContext context) {
    final app_auth.AuthState authState = context.read<AuthBloc>().state;
    if (authState is app_auth.AuthAuthenticated) {
      return authState.user.empresaId ??
          '00000000-0000-0000-0000-000000000001';
    }
    final User? currentUser = Supabase.instance.client.auth.currentUser;
    if (currentUser != null) {
      return UserMapper.fromSupabaseUser(currentUser).empresaId ??
          '00000000-0000-0000-0000-000000000001';
    }
    return '00000000-0000-0000-0000-000000000001';
  }
}

/// Wrapper que coordina los popups de agenda y mantenimiento.
class _RoleStatsWithPopups extends StatefulWidget {
  const _RoleStatsWithPopups({required this.role, required this.soloAvisos});

  final UserRole role;
  final bool soloAvisos;

  @override
  State<_RoleStatsWithPopups> createState() => _RoleStatsWithPopupsState();
}

class _RoleStatsWithPopupsState extends State<_RoleStatsWithPopups> {
  bool _agendaPopupShown = false;
  bool _mantenimientoPopupShown = false;
  List<MantenimientoEntity> _mantenimientosPendientes =
      const <MantenimientoEntity>[];

  @override
  Widget build(BuildContext context) {
    return _buildMantenimientoListener(
      child: _buildAgendaListener(
        child: _buildContent(),
      ),
    );
  }

  /// Contenido principal: lee ambos blocs y construye las cards.
  Widget _buildContent() {
    if (widget.soloAvisos) {
      return const SizedBox.shrink();
    }
    // "Actualizar" del dashboard (nuevo HomeLoaded) recarga también los técnicos
    return BlocListener<HomeBloc, HomeState>(
      listenWhen: (HomeState previous, HomeState current) => previous is HomeLoaded && current is HomeLoaded,
      listener: (BuildContext context, HomeState _) {
        if (context.read<TecnicosEnTurnoBloc>().state is! TecnicosEnTurnoInitial) {
          context.read<TecnicosEnTurnoBloc>().add(const TecnicosEnTurnoRefreshed());
        }
        _recargarFlotaMaterial(context);
      },
      child: BlocBuilder<HomeBloc, HomeState>(
        builder: (BuildContext context, HomeState state) {
          return BlocBuilder<AgendaPendienteBloc, AgendaPendienteState>(
            builder: (BuildContext context, AgendaPendienteState agendaState) {
              int pendientesHoy = 0;
              if (agendaState is AgendaPendienteLoaded) {
                pendientesHoy = agendaState.pendientesHoy.length;
              }

              if (state is! HomeLoaded) {
                return const SizedBox.shrink();
              }

              final TecnicosEnTurnoState tecnicosState = context.watch<TecnicosEnTurnoBloc>().state;
              return RoleDashboardBuilder(
                role: widget.role,
                homeState: state,
                pendientesHoy: pendientesHoy,
                tecnicosState: tecnicosState,
                flotaMaterialState: context.watch<FlotaMaterialCubit>().state,
              );
            },
          );
        },
      ),
    );
  }

  /// Recarga ITS / solicitudes al pulsar "Actualizar" (solo las que ya se cargaron)
  void _recargarFlotaMaterial(BuildContext context) {
    final FlotaMaterialCubit cubit = context.read<FlotaMaterialCubit>();
    final FlotaMaterialState f = cubit.state;
    final bool its = f.its != null || f.errorIts;
    final bool solicitudes = f.solicitudesPendientes != null || f.errorSolicitudes;
    if (its || solicitudes) {
      cubit.cargar(its: its, solicitudes: solicitudes);
    }
  }

  /// Listener de mantenimientos próximos (solo si el rol tiene la card).
  Widget _buildMantenimientoListener({required Widget child}) {
    if (!DashboardRoleConfig.hasMantenimientoPopup(widget.role)) {
      return child;
    }

    return BlocListener<HomeBloc, HomeState>(
      listenWhen: (HomeState previous, HomeState current) {
        // Repoblar en cualquier HomeLoaded con mantenimientos (no solo en la
        // 1ª transición): si la 1ª emisión venía vacía (getAll tardó/falló) y
        // una posterior trae datos, el popup debe poder mostrarse.
        if (_mantenimientoPopupShown) {
          return false;
        }
        if (current is! HomeLoaded) {
          return false;
        }
        return current.mantenimientosProximosOVencidos.isNotEmpty;
      },
      listener: (BuildContext context, HomeState state) {
        if (state is HomeLoaded &&
            state.mantenimientosProximosOVencidos.isNotEmpty) {
          _mantenimientosPendientes = state.mantenimientosProximosOVencidos;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) {
              return;
            }
            _showMantenimientoPopup();
          });
        }
      },
      child: child,
    );
  }

  /// Listener de agenda pendientes (solo si el rol tiene la card).
  Widget _buildAgendaListener({required Widget child}) {
    if (!DashboardRoleConfig.hasAgendaPopup(widget.role)) {
      return child;
    }

    return BlocListener<AgendaPendienteBloc, AgendaPendienteState>(
      listenWhen: (AgendaPendienteState previous, AgendaPendienteState current) {
        if (_agendaPopupShown) {
          return false;
        }
        if (current is! AgendaPendienteLoaded) {
          return false;
        }
        if (current.pendientesHoy.isEmpty) {
          return false;
        }
        return previous is! AgendaPendienteLoaded;
      },
      listener: (BuildContext context, AgendaPendienteState state) {
        if (state is AgendaPendienteLoaded && state.pendientesHoy.isNotEmpty) {
          _agendaPopupShown = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) {
              return;
            }
            showAgendaPendientesPopupDialog(
              context: context,
              pendientes: state.pendientesHoy,
              userId: _getUserId(context),
            ).whenComplete(() {
              if (mounted) {
                setState(() => _agendaPopupShown = false);
                _showMantenimientoPopup();
              }
            });
          });
        }
      },
      child: child,
    );
  }

  void _showMantenimientoPopup() {
    if (_mantenimientoPopupShown || _agendaPopupShown) {
      return;
    }
    if (_mantenimientosPendientes.isEmpty) {
      return;
    }
    _mantenimientoPopupShown = true;

    final List<MantenimientoEntity> lista = _mantenimientosPendientes;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) {
        _mantenimientoPopupShown = false;
        return;
      }
      // await del Future<bool>: se resuelve tanto si el popup se abrió y se
      // cerró, como si no se abrió (todo visto hoy). Así el flag siempre se
      // resetea y no queda bloqueado en true para futuras aperturas.
      await showMantenimientosProximosPopupDialog(
        context: context,
        mantenimientos: lista,
        userId: _getUserId(context),
      );
      if (mounted) {
        setState(() {
          _mantenimientosPendientes = const <MantenimientoEntity>[];
          _mantenimientoPopupShown = false;
        });
      } else {
        _mantenimientoPopupShown = false;
      }
    });
  }

  String _getUserId(BuildContext context) {
    final app_auth.AuthState authState = context.read<AuthBloc>().state;
    if (authState is app_auth.AuthAuthenticated) {
      return authState.user.uid;
    }
    final User? currentUser = Supabase.instance.client.auth.currentUser;
    if (currentUser != null) {
      return currentUser.id;
    }
    return '';
  }
}
