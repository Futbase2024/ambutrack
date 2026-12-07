import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/offline/pendientes_sync_banner.dart';
import '../../../../core/widgets/states/states.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart' show AuthAuthenticated;
import '../../services/sincronizacion_traslados_service.dart';
import '../bloc/traslados_bloc.dart';
import '../bloc/traslados_event.dart';
import '../bloc/traslados_state.dart';
import '../cubit/incidencia_servicio_cubit.dart';
import '../cubit/traslado_detalle_extras_cubit.dart';
import '../widgets/detalle/detalle_accion_inferior.dart';
import '../widgets/detalle/detalle_cabecera.dart';
import '../widgets/detalle/detalle_movilidad.dart';
import '../widgets/detalle/detalle_observaciones.dart';
import '../widgets/detalle/detalle_paciente.dart';
import '../widgets/detalle/detalle_ruta.dart';
import '../widgets/detalle/detalle_servicio.dart';
import '../widgets/dialogs/traslado_aviso_dialogs.dart';
import '../widgets/incidencia/incidencia_pendiente_card.dart';

/// Gestión de un traslado: información + acción del siguiente estado
///
/// Diseño para uso en campo: la acción principal está SIEMPRE abajo, fija y
/// grande (deslizar para confirmar); la información se desplaza por encima.
class TrasladoDetallePage extends StatelessWidget {
  const TrasladoDetallePage({required this.idTraslado, this.trasladoInicial, super.key});

  final String idTraslado;

  /// Traslado ya conocido (desde la lista): se pinta al instante y permite
  /// trabajar sin cobertura
  final TrasladoEntity? trasladoInicial;

  @override
  Widget build(BuildContext context) {
    final Object authState = context.read<AuthBloc>().state;
    final String? conductorId = authState is AuthAuthenticated ? authState.personal?.id : null;

    if (conductorId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Traslado')),
        body: const SafeArea(
          child: AppErrorState(title: 'Sesión no válida', message: 'Vuelve a iniciar sesión para ver el traslado.'),
        ),
      );
    }

    return MultiBlocProvider(
      providers: <BlocProvider<dynamic>>[
        BlocProvider<TrasladosBloc>(
          // Primero el traslado (pinta el inicial al instante), después Realtime
          create: (_) => getIt<TrasladosBloc>()
            ..add(CargarTraslado(idTraslado, inicial: trasladoInicial))
            ..add(IniciarStreamEventos(conductorId)),
        ),
        BlocProvider<TrasladoDetalleExtrasCubit>(create: (_) => getIt<TrasladoDetalleExtrasCubit>()),
        BlocProvider<IncidenciaServicioCubit>(create: (_) => getIt<IncidenciaServicioCubit>()..iniciar(idTraslado)),
      ],
      child: _TrasladoDetalleView(idTraslado: idTraslado),
    );
  }
}

class _TrasladoDetalleView extends StatelessWidget {
  const _TrasladoDetalleView({required this.idTraslado});

  final String idTraslado;

  void _recargar(BuildContext context) => context.read<TrasladosBloc>().add(CargarTraslado(idTraslado));

  void _onEstado(BuildContext context, TrasladosState state) {
    final TrasladoEntity? seleccionado = state is TrasladosLoaded ? state.trasladoSeleccionado : null;
    if (seleccionado != null && seleccionado.id == idTraslado) {
      context.read<TrasladoDetalleExtrasCubit>().cargar(seleccionado);
    } else if (state is TrasladosAviso) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(state.mensaje), behavior: SnackBarBehavior.floating));
    } else if (state is TrasladoDesasignado && state.traslado.id == idTraslado) {
      mostrarTrasladoDesasignadoDialog(context, traslado: state.traslado, alCerrar: () => context.pop());
    } else if (state is TrasladoNoDisponible && state.idTraslado == idTraslado) {
      mostrarTrasladoNoDisponibleDialog(
        context,
        traslado: state.traslado,
        estado: state.estado,
        alCerrar: () => context.pop(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.gray50,
      appBar: AppBar(
        title: const Text('Gestionar traslado'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: <Widget>[
          IconButton(icon: const Icon(Icons.refresh), tooltip: 'Actualizar', onPressed: () => _recargar(context)),
        ],
      ),
      body: BlocConsumer<TrasladosBloc, TrasladosState>(
        listenWhen: (_, TrasladosState c) =>
            c is TrasladosAviso || c is TrasladoDesasignado || c is TrasladoNoDisponible || c is TrasladosLoaded,
        listener: _onEstado,
        // Solo cambios de datos; el estado "cambiando" lo pinta la barra inferior
        buildWhen: (_, TrasladosState c) => c is TrasladosLoaded || c is TrasladosLoading || c is TrasladosError,
        builder: (BuildContext context, TrasladosState state) {
          if (state is TrasladosError) {
            return SafeArea(child: AppErrorState(message: state.message, onRetry: () => _recargar(context)));
          }
          final TrasladoEntity? traslado = state is TrasladosLoaded ? state.trasladoSeleccionado : null;
          if (traslado == null || traslado.id != idTraslado) {
            return const SafeArea(child: AppListSkeleton(items: 3, itemHeight: 140));
          }
          return _Contenido(
            traslado: traslado,
            paciente: (state as TrasladosLoaded).pacienteSeleccionado,
            onRefrescar: () async => _recargar(context),
          );
        },
      ),
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido({required this.traslado, required this.paciente, required this.onRefrescar});

  final TrasladoEntity traslado;
  final PacienteEntity? paciente;
  final Future<void> Function() onRefrescar;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        PendientesSyncBanner(onReintentar: () => getIt<SincronizacionTrasladosService>().sincronizarAhora()),
        Expanded(
          child: SafeArea(
            bottom: false,
            child: RefreshIndicator(
              onRefresh: onRefrescar,
              child: ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: <Widget>[
                  IncidenciaPendienteCard(traslado: traslado, paciente: paciente),
                  DetalleCabecera(traslado: traslado),
                  DetalleObservaciones(traslado: traslado, paciente: paciente),
                  _SeccionesConExtras(traslado: traslado, paciente: paciente),
                ],
              ),
            ),
          ),
        ),
        DetalleAccionInferior(traslado: traslado, paciente: paciente),
      ],
    );
  }
}

/// Ruta y Servicio: usan los extras resueltos aparte (centros y tipo de ambulancia)
class _SeccionesConExtras extends StatelessWidget {
  const _SeccionesConExtras({required this.traslado, required this.paciente});

  final TrasladoEntity traslado;
  final PacienteEntity? paciente;

  @override
  Widget build(BuildContext context) {
    final TrasladoDetalleExtrasState extras = context.watch<TrasladoDetalleExtrasCubit>().state;
    return Column(
      children: <Widget>[
        DetallePaciente(traslado: traslado, paciente: paciente),
        DetalleMovilidad(traslado: traslado),
        DetalleRuta(
          traslado: traslado,
          paciente: paciente,
          centroOrigen: extras.centroOrigen,
          centroDestino: extras.centroDestino,
        ),
        DetalleServicio(traslado: traslado, tipoAmbulancia: extras.tipoAmbulancia),
      ],
    );
  }
}
