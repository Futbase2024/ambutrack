import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/cronometro_arranque.dart';
import '../../../../core/widgets/loading/app_skeleton.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../auth/presentation/utils/perfil_oficina.dart';
import '../../../checklist_ambulancia/domain/repositories/checklist_repository.dart';
import '../../../registro_horario/presentation/bloc/registro_horario_bloc.dart';
import '../../../registro_horario/presentation/bloc/registro_horario_event.dart';
import '../../../registro_horario/presentation/bloc/registro_horario_state.dart';
import '../../../registro_horario/presentation/utils/turno_activo.dart';
import '../cubit/checklist_hoy_cubit.dart';
import '../models/home_datos_turno.dart';
import '../widgets/alertas_caducidad_section.dart';
import '../widgets/home_accesos_rapidos.dart';
import '../widgets/home_header.dart';
import '../widgets/home_pendientes.dart';
import '../widgets/home_proximo_servicio.dart';
import '../widgets/home_resumen_jornada.dart';

/// Pestaña Inicio de AmbuTrack Mobile (diseño Stitch 02_inicio)
///
/// Cabecera fija con saludo, turno y notificaciones; debajo, pendientes de hoy,
/// avisos de caducidad, siguiente servicio, resumen del día y accesos rápidos.
class HomeAndroidPage extends StatefulWidget {
  const HomeAndroidPage({super.key});

  @override
  State<HomeAndroidPage> createState() => _HomeAndroidPageState();
}

class _HomeAndroidPageState extends State<HomeAndroidPage> with WidgetsBindingObserver {
  /// Se incrementa en cada refresco para recargar servicios y resumen
  int _refreshCount = 0;

  /// Repinta cada minuto (sin recargar datos) para que el aviso de turno
  /// pasado de hora aparezca aunque la pantalla se quede abierta
  Timer? _reloj;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _cargarEstadoTurno();
    _reloj = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _reloj?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      debugPrint('🏠 [HomeAndroidPage] App resumed, recargando datos...');
      _refrescar();
    }
  }

  void _cargarEstadoTurno() {
    debugPrint('🏠 [HomeAndroidPage] Cargando estado del turno...');
    context.read<RegistroHorarioBloc>().add(const ObtenerContextoTurno());
  }

  void _refrescar() {
    _cargarEstadoTurno();
    if (mounted) {
      setState(() => _refreshCount++);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.surface,
      child: BlocBuilder<AuthBloc, AuthState>(
        builder: (BuildContext context, AuthState authState) {
          if (authState is! AuthAuthenticated) {
            return const SafeArea(child: _HomeSkeleton());
          }

          return BlocBuilder<RegistroHorarioBloc, RegistroHorarioState>(
            // Solo estados con el turno conocido (o error): evita parpadeos al fichar o recargar
            buildWhen: (RegistroHorarioState _, RegistroHorarioState actual) =>
                turnoActivoDe(actual) != null || actual is RegistroHorarioError,
            builder: (BuildContext context, RegistroHorarioState registroState) {
              // Primera carga: aún no se sabe si hay turno
              if (registroState is RegistroHorarioInitial) {
                return const SafeArea(child: _HomeSkeleton());
              }
              CronometroArranque.marcaUnaVez('Inicio: cabecera y contenido pintados');
              final HomeDatosTurno turno = HomeDatosTurno.desde(registroState);
              return Column(
                children: <Widget>[
                  HomeHeader(
                    nombre: authState.personal?.nombreCompleto ?? authState.user.nombreCompleto ?? 'Usuario',
                    turno: turno,
                  ),
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: () async {
                        debugPrint('🏠 [HomeAndroidPage] Pull-to-refresh activado');
                        _refrescar();
                        await Future<void>.delayed(const Duration(milliseconds: 500));
                      },
                      color: AppColors.primary,
                      child: _HomeContenido(authState: authState, turno: turno, refreshCount: _refreshCount),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

/// Contenido desplazable de Inicio
class _HomeContenido extends StatelessWidget {
  const _HomeContenido({required this.authState, required this.turno, required this.refreshCount});

  final AuthAuthenticated authState;
  final HomeDatosTurno turno;
  final int refreshCount;

  @override
  Widget build(BuildContext context) {
    final String idConductor = authState.personal?.id ?? authState.user.id;
    final String? personalId = authState.personal?.id;
    final bool oficina = esPerfilOficina(authState);

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: <Widget>[
        // Turno sin iniciar / sin cerrar y checklist de hoy: no ocupa espacio si todo está al día
        BlocProvider<ChecklistHoyCubit>(
          key: ValueKey<String>('pendientes-$refreshCount-${turno.activo}'),
          create: (_) {
            final ChecklistHoyCubit cubit = ChecklistHoyCubit(getIt<ChecklistRepository>());
            if (turno.activo && !oficina && personalId != null) {
              cubit.cargar(personalId);
            }
            return cubit;
          },
          child: HomePendientes(turno: turno, oficina: oficina, personalId: personalId),
        ),
        // Avisos de caducidad del vehículo: no ocupa espacio si todo está en orden
        if (!oficina) const AlertasCaducidadHomeSection(),
        if (turno.activo) ...<Widget>[
          if (!oficina)
            HomeProximoServicio(key: ValueKey<String>('servicio-$refreshCount'), idConductor: idConductor),
          if (personalId != null) ...<Widget>[
            const SizedBox(height: 16),
            HomeResumenJornada(key: ValueKey<String>('resumen-$refreshCount'), personalId: personalId),
          ],
        ],
        const SizedBox(height: 24),
        HomeAccesosRapidos(turno: turno, oficina: oficina),
      ],
    );
  }
}

/// Esqueleto de Inicio mientras se verifica la sesión
class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: const <Widget>[
        AppSkeleton(width: 240, height: 24),
        SizedBox(height: 10),
        AppSkeleton(width: 200, height: 22, radius: 11),
        SizedBox(height: 28),
        AppSkeleton(height: 230, radius: 16),
        SizedBox(height: 16),
        AppSkeleton(height: 74, radius: 12),
        SizedBox(height: 24),
        AppSkeleton(height: 220, radius: 12),
      ],
    );
  }
}
