import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_sizes.dart';
import '../../../../core/widgets/offline/pendientes_sync_banner.dart';
import '../../../../core/widgets/states/states.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart' show AuthAuthenticated;
import '../../services/sincronizacion_traslados_service.dart';
import '../bloc/traslados_bloc.dart';
import '../bloc/traslados_event.dart';
import '../bloc/traslados_state.dart';
import '../../../consumo_material/presentation/widgets/detalle_material_usado.dart';
import '../../../encuesta_satisfaccion/presentation/widgets/detalle_encuesta_satisfaccion.dart';
import '../cubit/incidencia_servicio_cubit.dart';
import '../cubit/traslado_cronologia_cubit.dart';
import '../cubit/traslado_detalle_extras_cubit.dart';
import '../widgets/detalle/detalle_accion_inferior.dart';
import '../widgets/detalle/detalle_cabecera.dart';
import '../widgets/detalle/detalle_cronologia.dart';
import '../widgets/detalle/detalle_observaciones.dart';
import '../widgets/detalle/detalle_paciente.dart';
import '../widgets/detalle/detalle_ruta.dart';
import '../widgets/detalle/detalle_ruta_punto.dart';
import '../widgets/detalle/detalle_servicio.dart';
import '../widgets/detalle/detalle_timeline.dart';
import '../widgets/dialogs/traslado_aviso_dialogs.dart';
import '../widgets/incidencia/incidencia_pendiente_card.dart';
import '../widgets/incidencia/incidencias_resueltas_card.dart';

/// Gestión de un traslado: información + acción del siguiente estado
///
/// Diseño Stitch (docs/design/stitch/03_detalle_traslado): cabecera compacta
/// arriba, tarjetas debajo y la acción principal SIEMPRE abajo, fija y grande
/// (deslizar para confirmar).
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
        BlocProvider<TrasladoCronologiaCubit>(create: (_) => getIt<TrasladoCronologiaCubit>()),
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

  /// Cierra ESTA pantalla aunque haya otras rutas encima
  ///
  /// La anulación llega a la vez como notificación in-app (otro diálogo en el
  /// navegador raíz). `context.pop()` cerraba la ruta de arriba, es decir ese
  /// diálogo, y el conductor se quedaba dentro del traslado anulado.
  void _cerrarDetalle(BuildContext context) {
    final ModalRoute<Object?>? ruta = ModalRoute.of(context);
    if (ruta == null || !ruta.isActive) return;
    final NavigatorState navegador = Navigator.of(context);
    navegador.popUntil((Route<dynamic> r) => r == ruta);
    navegador.pop();
  }

  void _onEstado(BuildContext context, TrasladosState state) {
    final TrasladoEntity? seleccionado = state is TrasladosLoaded ? state.trasladoSeleccionado : null;
    if (seleccionado != null && seleccionado.id == idTraslado) {
      context.read<TrasladoDetalleExtrasCubit>().cargar(seleccionado);
      context.read<TrasladoCronologiaCubit>().cargar(seleccionado);
    } else if (state is TrasladosAviso) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(state.mensaje), behavior: SnackBarBehavior.floating));
    } else if (state is TrasladoDesasignado && state.traslado.id == idTraslado) {
      mostrarTrasladoDesasignadoDialog(context, traslado: state.traslado, alCerrar: () => _cerrarDetalle(context));
    } else if (state is TrasladoNoDisponible && state.idTraslado == idTraslado) {
      mostrarTrasladoNoDisponibleDialog(
        context,
        traslado: state.traslado,
        estado: state.estado,
        alCerrar: () => _cerrarDetalle(context),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        bottom: false,
        child: BlocConsumer<TrasladosBloc, TrasladosState>(
          listenWhen: (_, TrasladosState c) =>
              c is TrasladosAviso || c is TrasladoDesasignado || c is TrasladoNoDisponible || c is TrasladosLoaded,
          listener: _onEstado,
          // Solo cambios de datos; el estado "cambiando" lo pinta la barra inferior
          buildWhen: (_, TrasladosState c) => c is TrasladosLoaded || c is TrasladosLoading || c is TrasladosError,
          builder: (BuildContext context, TrasladosState state) {
            if (state is TrasladosError) {
              return _SinDatos(child: AppErrorState(message: state.message, onRetry: () => _recargar(context)));
            }
            final TrasladoEntity? traslado = state is TrasladosLoaded ? state.trasladoSeleccionado : null;
            if (traslado == null || traslado.id != idTraslado) {
              return const _SinDatos(child: AppListSkeleton(items: 3, itemHeight: 140));
            }
            return _Contenido(
              traslado: traslado,
              paciente: (state as TrasladosLoaded).pacienteSeleccionado,
              onRefrescar: () async => _recargar(context),
            );
          },
        ),
      ),
    );
  }
}

/// Cargando o error: misma cabecera (sin estado) para poder volver
class _SinDatos extends StatelessWidget {
  const _SinDatos({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        const DetalleCabecera(estado: null),
        Expanded(child: child),
      ],
    );
  }
}

/// Diseño Stitch 03_detalle_traslado (sin mapa): cabecera, tarjetas y acción fija abajo
class _Contenido extends StatelessWidget {
  const _Contenido({required this.traslado, required this.paciente, required this.onRefrescar});

  final TrasladoEntity traslado;
  final PacienteEntity? paciente;
  final Future<void> Function() onRefrescar;

  @override
  Widget build(BuildContext context) {
    final TrasladoEntity t = traslado;
    // Centros resueltos aparte: dan la dirección real y las coordenadas para navegar
    final TrasladoDetalleExtrasState extras = context.watch<TrasladoDetalleExtrasCubit>().state;
    final PuntoRuta origen = PuntoRuta.desde(
      etiqueta: 'Origen',
      color: AppColors.primary,
      tipo: t.tipoOrigen,
      valor: t.origen,
      ubicacionCentro: t.origenUbicacionCentro,
      centro: extras.centroOrigen,
      paciente: paciente,
    );
    final PuntoRuta destino = PuntoRuta.desde(
      etiqueta: 'Destino',
      color: AppColors.secondary,
      tipo: t.tipoDestino,
      valor: t.destino,
      ubicacionCentro: t.destinoUbicacionCentro,
      centro: extras.centroDestino,
      paciente: paciente,
    );
    final EstadoTraslado? estado = EstadoTraslado.fromValue(t.estado);

    return Column(
      children: <Widget>[
        PendientesSyncBanner(onReintentar: () => getIt<SincronizacionTrasladosService>().sincronizarAhora()),
        Expanded(
          child: RefreshIndicator(
            onRefresh: onRefrescar,
            child: ListView(
              padding: const EdgeInsets.only(bottom: AppSizes.spacingMedium),
              children: <Widget>[
                DetalleCabecera(estado: estado),
                IncidenciaPendienteCard(traslado: t, paciente: paciente),
                Padding(
                  padding: const EdgeInsets.only(
                    left: AppSizes.paddingMedium,
                    right: AppSizes.paddingMedium,
                    top: AppSizes.paddingMedium,
                  ),
                  child: Column(
                    children: <Widget>[
                      DetalleTimeline(traslado: t),
                      DetallePaciente(traslado: t, paciente: paciente),
                      DetalleRuta(traslado: t, origen: origen, destino: destino, paciente: paciente),
                      const IncidenciasResueltasCard(),
                      DetalleMaterialUsado(traslado: t),
                      DetalleEncuestaSatisfaccion(traslado: t),
                      DetalleObservaciones(traslado: t, paciente: paciente),
                      DetalleDatosPaciente(paciente: paciente),
                      DetalleServicio(traslado: t, tipoAmbulancia: extras.tipoAmbulancia),
                      const DetalleCronologia(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        DetalleAccionInferior(traslado: t, paciente: paciente),
      ],
    );
  }
}
