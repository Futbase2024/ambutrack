import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/offline/con_banner_pendientes.dart';
import '../../../../core/widgets/states/states.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../bloc/registro_horario_bloc.dart';
import '../bloc/registro_horario_event.dart';
import '../bloc/registro_horario_state.dart';
import '../widgets/boton_registro_circular_widget.dart';
import '../widgets/cambiar_vehiculo_dialog.dart';
import '../widgets/fichaje/control_horario_card.dart';
import '../widgets/fichaje/fichaje_cabecera.dart';
import '../widgets/fichaje/resumen_semana.dart';
import '../widgets/finalizar_jornada/finalizar_jornada_dialog.dart';
import '../widgets/inicio_turno/solicitar_inicio_turno.dart';
import '../widgets/info_turno_grupo.dart';
import '../widgets/registro_horario_feedback.dart';
import '../widgets/ubicacion_fichaje_dialog.dart';

/// Pantalla "Fichaje" (rediseño Stitch 04_fichaje)
///
/// Reloj en vivo, botón de entrada/salida con anillo de progreso y GPS,
/// horas de hoy y de la semana, jornadas de la semana e información del turno.
class RegistroHorarioPage extends StatefulWidget {
  const RegistroHorarioPage({super.key});

  @override
  State<RegistroHorarioPage> createState() => _RegistroHorarioPageState();
}

class _RegistroHorarioPageState extends State<RegistroHorarioPage> {
  /// Fichaje en curso: entrada → resumen de caducidades; salida → cierre en modo compartido
  FichajeEnCurso _fichajeEnCurso = FichajeEnCurso.ninguno;

  @override
  void initState() {
    super.initState();
    // Cargar contexto completo (registros + información contextual)
    context.read<RegistroHorarioBloc>().add(const ObtenerContextoTurno());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: <Widget>[
          const FichajeCabecera(),
          Expanded(
            child: SafeArea(
              top: false,
              child: ConBannerPendientes(
                child: BlocConsumer<RegistroHorarioBloc, RegistroHorarioState>(
                  listener: (BuildContext context, RegistroHorarioState state) {
                    if (state is RegistroHorarioSuccess || state is RegistroHorarioError) {
                      mostrarResultadoRegistro(context, state, fichaje: _fichajeEnCurso);
                      _fichajeEnCurso = FichajeEnCurso.ninguno;
                    }
                  },
                  builder: (BuildContext context, RegistroHorarioState state) => switch (state) {
                    RegistroHorarioLoadedWithContext() => _ContenidoFichaje(
                        state: state,
                        onRecargar: _recargar,
                        onFichar: (double? lat, double? lon, double? precision, String? observaciones) =>
                            _onFichar(context, state.estadoActual, lat, lon, precision, observaciones),
                        onCambiarVehiculo: _puedeCambiarVehiculo(state)
                            ? () => _mostrarDialogoCambioVehiculo(context, state.vehiculo!)
                            : null,
                        onVerUbicacion: _tieneUbicacion(state.ultimoRegistro)
                            ? () => _mostrarMapaUbicacion(context, state.ultimoRegistro!)
                            : null,
                      ),
                    RegistroHorarioFichando() => const _Cargando(mensaje: 'Registrando fichaje...'),
                    RegistroHorarioError() => AppErrorState(message: state.mensaje, onRetry: _recargar),
                    _ => const _Cargando(),
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _recargar() => context.read<RegistroHorarioBloc>().add(const ObtenerContextoTurno());

  /// Maneja el evento de fichar (entrada o salida)
  ///
  /// La entrada abre la hoja "Iniciar turno" (o una confirmación simple
  /// en puestos sin vehículo) antes de fichar.
  Future<void> _onFichar(
    BuildContext context,
    EstadoFichaje estadoActual,
    double? lat,
    double? lon,
    double? precision,
    String? observaciones,
  ) async {
    final AuthState authState = context.read<AuthBloc>().state;
    final String? idPersonal = authState is AuthAuthenticated ? authState.personal?.id : null;
    if (idPersonal == null) {
      return;
    }
    final RegistroHorarioBloc bloc = context.read<RegistroHorarioBloc>();

    if (estadoActual == EstadoFichaje.fuera) {
      final RegistroHorarioEvent? evento = await solicitarInicioTurno(
        context,
        idPersonal: idPersonal,
        latitud: lat,
        longitud: lon,
        precisionGps: precision,
        observaciones: observaciones,
      );
      if (evento == null) {
        return;
      }
      _fichajeEnCurso = FichajeEnCurso.entrada;
      bloc.add(evento);
    } else {
      final RegistroHorarioState state = bloc.state;
      final RegistroHorarioEntity? entrada = state is RegistroHorarioLoadedWithContext ? state.entradaJornada : null;
      final String? matricula = state is RegistroHorarioLoadedWithContext
          ? state.vehiculo?.matricula ?? entrada?.vehiculoMatricula
          : null;
      final bool confirmado = await showFinalizarJornadaDialog(
        context,
        idPersonal: idPersonal,
        entrada: entrada?.tipo.toLowerCase() == 'entrada' ? entrada?.fechaHora : null,
        matricula: matricula,
      );
      if (!confirmado) {
        return;
      }
      _fichajeEnCurso = FichajeEnCurso.salida;
      bloc.add(
        FicharSalida(
          latitud: lat,
          longitud: lon,
          precisionGps: precision,
          observaciones: observaciones,
        ),
      );
    }
  }

  /// Solo se puede cambiar de vehículo estando en turno con uno asignado
  bool _puedeCambiarVehiculo(RegistroHorarioLoadedWithContext state) {
    return state.estadoActual == EstadoFichaje.dentro && state.vehiculo != null;
  }

  bool _tieneUbicacion(RegistroHorarioEntity? registro) {
    return registro != null && registro.latitud != null && registro.longitud != null;
  }

  /// Muestra el mapa con la ubicación del fichaje
  void _mostrarMapaUbicacion(BuildContext context, RegistroHorarioEntity registro) {
    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (context) => UbicacionFichajeDialog(registro: registro),
    );
  }

  /// Muestra el diálogo para cambiar de vehículo
  void _mostrarDialogoCambioVehiculo(
    BuildContext context,
    VehiculoEntity vehiculoActual,
  ) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => CambiarVehiculoDialog(
        vehiculoActual: vehiculoActual,
      ),
    );
  }
}

/// Contenido con datos: control horario, resumen de la semana y turno
class _ContenidoFichaje extends StatelessWidget {
  const _ContenidoFichaje({
    required this.state,
    required this.onRecargar,
    required this.onFichar,
    this.onCambiarVehiculo,
    this.onVerUbicacion,
  });

  final RegistroHorarioLoadedWithContext state;
  final VoidCallback onRecargar;
  final OnFichar onFichar;
  final VoidCallback? onCambiarVehiculo;
  final VoidCallback? onVerUbicacion;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () async => onRecargar(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
        physics: const AlwaysScrollableScrollPhysics(),
        children: <Widget>[
          ControlHorarioCard(
            estadoActual: state.estadoActual,
            entrada: state.entradaJornada?.fechaHora,
            finPrevisto: state.finPrevisto,
            onFichar: onFichar,
          ),
          const SizedBox(height: 24),
          ResumenSemana(fichajes: state.fichajesSemana),
          const SizedBox(height: 24),
          const TituloSeccionFichaje('Mi turno'),
          const SizedBox(height: 12),
          InfoTurnoGrupo(
            vehiculo: state.vehiculo,
            companero: state.companero,
            ultimoRegistro: state.ultimoRegistro,
            proximoTurno: state.proximoTurno,
            onCambiarVehiculo: onCambiarVehiculo,
            onVerUbicacion: onVerUbicacion,
          ),
        ],
      ),
    );
  }
}

/// Indicador de carga con mensaje opcional
class _Cargando extends StatelessWidget {
  const _Cargando({this.mensaje});

  final String? mensaje;

  @override
  Widget build(BuildContext context) {
    final String? mensaje = this.mensaje;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const CircularProgressIndicator(color: AppColors.primary),
          if (mensaje != null) ...<Widget>[
            const SizedBox(height: 16),
            Text(mensaje, style: AppTextStyles.body.copyWith(color: AppColors.onSurfaceMuted)),
          ],
        ],
      ),
    );
  }
}
