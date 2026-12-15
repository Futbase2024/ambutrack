import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/offline/pendientes_sync_banner.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart' show AuthAuthenticated, AuthState;
import '../../domain/repositories/traslados_repository.dart';
import '../../services/avisos_traslado_en_pantalla.dart';
import '../../services/sincronizacion_traslados_service.dart';
import '../bloc/traslados_bloc.dart';
import '../bloc/traslados_event.dart';
import '../bloc/traslados_state.dart';
import '../cubit/servicios_dia_cubit.dart';
import '../widgets/dialogs/traslado_aviso_dialogs.dart';
import '../widgets/lista/servicios_cabecera.dart';
import '../widgets/lista/servicios_lista.dart';
import '../widgets/lista/servicios_sin_conexion_banner.dart';

/// Página principal de servicios/traslados
class ServiciosPage extends StatelessWidget {
  const ServiciosPage({super.key});

  @override
  Widget build(BuildContext context) {
    // ✅ create (no .value): el BLoC es factory; así se crea una sola vez por
    // página y se cierra al salir (antes se creaba uno nuevo en cada build)
    final AuthState auth = context.read<AuthBloc>().state;
    final String idConductor = auth is AuthAuthenticated ? (auth.personal?.id ?? auth.user.id) : '';
    return BlocProvider<TrasladosBloc>(
      create: (_) => getIt<TrasladosBloc>(),
      // Día elegido en la tira + servicios ya cerrados de ese día
      child: BlocProvider<ServiciosDiaCubit>(
        create: (_) =>
            ServiciosDiaCubit(repository: getIt<TrasladosRepository>(), idConductor: idConductor)..recargar(),
        child: const _ServiciosView(),
      ),
    );
  }
}

class _ServiciosView extends StatefulWidget {
  const _ServiciosView();

  @override
  State<_ServiciosView> createState() => _ServiciosViewState();
}

class _ServiciosViewState extends State<_ServiciosView> {
  bool _mostrandoAviso = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _iniciar());
  }

  void _iniciar() {
    if (!mounted) return;
    final Object authState = context.read<AuthBloc>().state;
    if (authState is! AuthAuthenticated) return;
    final String idConductor = authState.personal?.id ?? authState.user.id;
    context.read<TrasladosBloc>().add(IniciarStreamEventos(idConductor));
  }

  Future<void> _onEstado(BuildContext context, TrasladosState state) async {
    if (state is TrasladosAviso) {
      // Aviso no crítico con datos en pantalla (permitido como SnackBar)
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(state.mensaje), behavior: SnackBarBehavior.floating));
      return;
    }
    if (_mostrandoAviso) return;
    if (state is TrasladoAsignado) {
      if (!AvisosTrasladoEnPantalla.primeraVez(state.traslado.id, asignado: true)) return;
      _mostrandoAviso = true;
      await mostrarTrasladoAsignadoDialog(context, traslado: state.traslado, esReasignacion: state.esReasignacion);
      _mostrandoAviso = false;
    } else if (state is TrasladoDesasignado) {
      if (!AvisosTrasladoEnPantalla.primeraVez(state.traslado.id, asignado: false)) return;
      _mostrandoAviso = true;
      await mostrarTrasladoDesasignadoDialog(context, traslado: state.traslado);
      _mostrandoAviso = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: BlocListener<TrasladosBloc, TrasladosState>(
        listenWhen: (_, TrasladosState c) => c is TrasladoAsignado || c is TrasladoDesasignado || c is TrasladosAviso,
        listener: _onEstado,
        child: Column(
          children: <Widget>[
            // La cabecera ya incluye el SafeArea superior
            const ServiciosCabecera(),
            ServiciosSinConexionBanner(connectionManager: context.read<TrasladosBloc>().connectionManager),
            PendientesSyncBanner(onReintentar: _sincronizar),
            Expanded(child: ServiciosLista(onReintentar: _iniciar)),
          ],
        ),
      ),
    );
  }

  Future<void> _sincronizar() async {
    final TrasladosBloc bloc = context.read<TrasladosBloc>();
    final int enviados = await getIt<SincronizacionTrasladosService>().sincronizarAhora();
    if (enviados > 0 && !bloc.isClosed) bloc.add(const RefrescarTraslados());
  }
}
