import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/widgets/states/states.dart';
import '../../bloc/traslados_bloc.dart';
import '../../bloc/traslados_event.dart';
import '../../bloc/traslados_state.dart';
import '../cambio_estado/cambio_estado_flow.dart';
import '../traslado_card_container.dart';
import 'servicios_filtro.dart';

/// Lista de traslados activos de hoy
///
/// Solo se reconstruye cuando cambia el CONJUNTO de traslados visibles; cada
/// tarjeta se actualiza sola mediante [TrasladoCardContainer].
class ServiciosLista extends StatelessWidget {
  const ServiciosLista({super.key, required this.onReintentar});

  final VoidCallback onReintentar;

  static List<String> _idsVisibles(TrasladosLoaded s) =>
      ServiciosFiltro.activosDeHoy(s.traslados).map((TrasladoEntity t) => t.id).toList();

  static bool _debeReconstruir(TrasladosState previo, TrasladosState actual) {
    if (actual is TrasladosLoading || actual is TrasladosError) return true;
    if (actual is! TrasladosLoaded) return false; // estados transitorios
    if (previo is! TrasladosLoaded) return true;
    return !listEquals(_idsVisibles(previo), _idsVisibles(actual));
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TrasladosBloc, TrasladosState>(
      buildWhen: _debeReconstruir,
      builder: (BuildContext context, TrasladosState state) {
        if (state is TrasladosError) {
          return AppErrorState(message: state.message, onRetry: onReintentar);
        }
        if (state is! TrasladosLoaded) return const AppListSkeleton();

        final List<TrasladoEntity> traslados = ServiciosFiltro.activosDeHoy(state.traslados);
        return RefreshIndicator(
          onRefresh: () => _refrescar(context),
          child: traslados.isEmpty
              ? const AppEmptyState(
                  icon: Icons.inbox_outlined,
                  title: 'No hay traslados',
                  message: 'No tienes traslados activos para hoy.\nDesliza hacia abajo para actualizar.',
                )
              : _Lista(traslados: traslados),
        );
      },
    );
  }

  /// Espera a que llegue la lista nueva (o 5 s) en lugar de un retardo fijo
  static Future<void> _refrescar(BuildContext context) async {
    final TrasladosBloc bloc = context.read<TrasladosBloc>();
    final Future<void> fin = bloc.stream
        .firstWhere((TrasladosState s) => s is TrasladosLoaded)
        .timeout(const Duration(seconds: 5), onTimeout: () => bloc.state);
    bloc.add(const RefrescarTraslados());
    await fin;
  }
}

class _Lista extends StatelessWidget {
  const _Lista({required this.traslados});

  final List<TrasladoEntity> traslados;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSizes.paddingMedium),
      itemCount: traslados.length,
      itemBuilder: (BuildContext context, int index) {
        final TrasladoEntity traslado = traslados[index];
        return TrasladoCardContainer(
          trasladoId: traslado.id,
          onTap: () async {
            final TrasladosBloc bloc = context.read<TrasladosBloc>();
            final TrasladosState s = bloc.state;
            final TrasladoEntity actual = (s is TrasladosLoaded ? s.getTrasladoById(traslado.id) : null) ?? traslado;
            await context.push('/servicios/${traslado.id}', extra: actual);
            // Al volver se refresca (el detalle usa su propio BLoC)
            if (!bloc.isClosed) bloc.add(const RefrescarTraslados());
          },
          onCambiarEstado: (EstadoTraslado nuevoEstado) {
            final TrasladosState s = context.read<TrasladosBloc>().state;
            final TrasladoEntity actual = (s is TrasladosLoaded ? s.getTrasladoById(traslado.id) : null) ?? traslado;
            CambioEstadoFlow.ejecutar(context, traslado: actual, nuevoEstado: nuevoEstado);
          },
        );
      },
    );
  }
}
