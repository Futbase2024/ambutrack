import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/states/states.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart' show AuthAuthenticated;
import '../../domain/ruta_compartida_conductor.dart';
import '../bloc/traslados_bloc.dart';
import '../bloc/traslados_event.dart';
import '../bloc/traslados_state.dart';
import '../cubit/ruta_mapa_cubit.dart';
import '../widgets/lista/servicios_filtro.dart';
import '../widgets/ruta_mapa/ruta_mapa_vista.dart';
import '../widgets/ruta_mapa/ruta_paradas_lista.dart';

/// Ruta compartida completa del conductor: mapa con el recorrido arriba y las
/// paradas en orden abajo (como el diálogo de la web, solo consulta).
/// Se actualiza en tiempo real con cada cambio de estado.
class RutaCompartidaPage extends StatelessWidget {
  const RutaCompartidaPage({super.key, this.dia});

  /// Día de la ruta (null = hoy)
  final DateTime? dia;

  @override
  Widget build(BuildContext context) {
    final Object auth = context.read<AuthBloc>().state;
    final String? conductorId = auth is AuthAuthenticated ? auth.personal?.id : null;
    return Scaffold(
      appBar: AppBar(title: const Text('Ruta compartida')),
      body: SafeArea(
        top: false,
        child: conductorId == null
            ? const AppErrorState(title: 'Sesión no válida', message: 'Vuelve a iniciar sesión para ver la ruta.')
            : MultiBlocProvider(
                providers: <BlocProvider<dynamic>>[
                  BlocProvider<TrasladosBloc>(
                    create: (_) => getIt<TrasladosBloc>()..add(IniciarStreamEventos(conductorId)),
                  ),
                  BlocProvider<RutaMapaCubit>(create: (_) => getIt<RutaMapaCubit>()),
                ],
                child: _Vista(dia: dia ?? DateTime.now()),
              ),
      ),
    );
  }
}

class _Vista extends StatelessWidget {
  const _Vista({required this.dia});

  final DateTime dia;

  RutaCompartidaConductor _ruta(TrasladosLoaded s) => RutaCompartidaConductor.de(
        ServiciosFiltro.delDia(activos: s.traslados, cerrados: const <TrasladoEntity>[], dia: dia),
      );

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<TrasladosBloc, TrasladosState>(
      listenWhen: (_, TrasladosState c) => c is TrasladosLoaded,
      listener: (BuildContext context, TrasladosState s) =>
          context.read<RutaMapaCubit>().actualizar(_ruta(s as TrasladosLoaded)),
      buildWhen: (_, TrasladosState c) => c is TrasladosLoaded || c is TrasladosLoading || c is TrasladosError,
      builder: (BuildContext context, TrasladosState s) {
        if (s is TrasladosError) return AppErrorState(message: s.message);
        if (s is! TrasladosLoaded) return const _Cargando();
        final RutaCompartidaConductor ruta = _ruta(s);
        if (ruta.vacia) {
          return const AppEmptyState(
            icon: Icons.alt_route,
            title: 'Sin ruta compartida',
            message: 'No tienes paradas pendientes en una ruta compartida este día.',
          );
        }
        return BlocBuilder<RutaMapaCubit, RutaMapaState>(
          builder: (BuildContext context, RutaMapaState mapa) => Column(
            children: <Widget>[
              Expanded(
                flex: 5,
                child: mapa.cargando
                    ? const ColoredBox(color: AppColors.surfaceSubtle, child: _Cargando())
                    : RutaMapaVista(ruta: ruta, mapa: mapa),
              ),
              Expanded(flex: 6, child: RutaParadasLista(ruta: ruta, puntos: mapa.puntos)),
            ],
          ),
        );
      },
    );
  }
}

class _Cargando extends StatelessWidget {
  const _Cargando();

  @override
  Widget build(BuildContext context) => const Center(child: CircularProgressIndicator(color: AppColors.primary));
}
