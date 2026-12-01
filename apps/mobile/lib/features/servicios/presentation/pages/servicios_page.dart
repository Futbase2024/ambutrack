import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/realtime/connection_status_indicator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/offline/pendientes_sync_banner.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart' show AuthAuthenticated;
import '../../services/sincronizacion_traslados_service.dart';
import '../bloc/traslados_bloc.dart';
import '../bloc/traslados_event.dart';
import '../bloc/traslados_state.dart';
import '../widgets/dialogs/traslado_aviso_dialogs.dart';
import '../widgets/lista/servicios_header.dart';
import '../widgets/lista/servicios_lista.dart';

/// Página principal de servicios/traslados
class ServiciosPage extends StatelessWidget {
  const ServiciosPage({super.key});

  @override
  Widget build(BuildContext context) {
    // ✅ create (no .value): el BLoC es factory; así se crea una sola vez por
    // página y se cierra al salir (antes se creaba uno nuevo en cada build)
    return BlocProvider<TrasladosBloc>(
      create: (_) => getIt<TrasladosBloc>(),
      child: const _ServiciosView(),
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
      _mostrandoAviso = true;
      await mostrarTrasladoAsignadoDialog(context, traslado: state.traslado, esReasignacion: state.esReasignacion);
      _mostrandoAviso = false;
    } else if (state is TrasladoDesasignado) {
      _mostrandoAviso = true;
      await mostrarTrasladoDesasignadoDialog(context, traslado: state.traslado);
      _mostrandoAviso = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.gray50,
      appBar: AppBar(
        title: const Text('Mis Servicios'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: () => context.push('/servicios/historico'),
            tooltip: 'Histórico de servicios',
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: ConnectionStatusIndicator(connectionManager: context.read<TrasladosBloc>().connectionManager),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: BlocListener<TrasladosBloc, TrasladosState>(
          listenWhen: (_, TrasladosState c) => c is TrasladoAsignado || c is TrasladoDesasignado || c is TrasladosAviso,
          listener: _onEstado,
          child: Column(
            children: <Widget>[
              PendientesSyncBanner(onReintentar: _sincronizar),
              const ServiciosHeader(),
              Expanded(child: ServiciosLista(onReintentar: _iniciar)),
            ],
          ),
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
