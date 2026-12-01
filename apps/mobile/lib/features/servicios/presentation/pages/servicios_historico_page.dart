import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_sizes.dart';
import '../../../../core/widgets/states/states.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart' show AuthAuthenticated, AuthState;
import '../bloc/traslados_bloc.dart';
import '../bloc/traslados_event.dart';
import '../bloc/traslados_state.dart';
import '../widgets/historico/historico_estado_chips.dart';
import '../widgets/historico/historico_filtro.dart';
import '../widgets/historico/historico_header.dart';
import '../widgets/traslado_card.dart';

/// Histórico de servicios (incluye finalizados) por rango de fechas
class ServiciosHistoricoPage extends StatelessWidget {
  const ServiciosHistoricoPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<TrasladosBloc>(
      create: (_) => getIt<TrasladosBloc>(),
      child: const _HistoricoView(),
    );
  }
}

class _HistoricoView extends StatefulWidget {
  const _HistoricoView();

  @override
  State<_HistoricoView> createState() => _HistoricoViewState();
}

class _HistoricoViewState extends State<_HistoricoView> {
  EstadoTraslado? _filtroEstado;
  late DateTime _desde;
  late DateTime _hasta;

  @override
  void initState() {
    super.initState();
    // Por defecto: últimos 30 días
    final DateTime ahora = DateTime.now();
    _hasta = DateTime(ahora.year, ahora.month, ahora.day);
    _desde = _hasta.subtract(const Duration(days: 30));
    _recargar();
  }

  /// Pide al servidor los traslados del conductor en el rango elegido
  void _recargar() {
    final AuthState authState = context.read<AuthBloc>().state;
    final String? idConductor = authState is AuthAuthenticated ? authState.personal?.id : null;
    if (idConductor == null) return;
    context.read<TrasladosBloc>().add(CargarHistoricoTraslados(idConductor: idConductor, desde: _desde, hasta: _hasta));
  }

  void _cambiarRango({DateTime? desde, DateTime? hasta}) {
    setState(() {
      _desde = desde ?? _desde;
      _hasta = hasta ?? _hasta;
    });
    _recargar();
  }

  List<TrasladoEntity> _filtrar(TrasladosState state) => state is TrasladosLoaded
      ? HistoricoFiltro.aplicar(state.traslados, desde: _desde, hasta: _hasta, estado: _filtroEstado)
      : const <TrasladoEntity>[];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.gray50,
      appBar: AppBar(
        title: const Text('Histórico de Servicios'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        leading: IconButton(icon: const Icon(Icons.arrow_back), tooltip: 'Volver', onPressed: () => context.pop()),
      ),
      body: SafeArea(
        child: BlocBuilder<TrasladosBloc, TrasladosState>(
          builder: (BuildContext context, TrasladosState state) {
            final List<TrasladoEntity> traslados = _filtrar(state);
            return Column(
              children: <Widget>[
                HistoricoHeader(
                  total: traslados.length,
                  desde: _desde,
                  hasta: _hasta,
                  onRango: _cambiarRango,
                  onRecargar: _recargar,
                ),
                HistoricoEstadoChips(
                  seleccionado: _filtroEstado,
                  onChanged: (EstadoTraslado? e) => setState(() => _filtroEstado = e),
                ),
                Expanded(child: _Cuerpo(state: state, traslados: traslados, filtro: _filtroEstado, onRecargar: _recargar)),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Cuerpo extends StatelessWidget {
  const _Cuerpo({required this.state, required this.traslados, required this.filtro, required this.onRecargar});

  final TrasladosState state;
  final List<TrasladoEntity> traslados;
  final EstadoTraslado? filtro;
  final VoidCallback onRecargar;

  @override
  Widget build(BuildContext context) {
    if (state is TrasladosError) {
      return AppErrorState(message: (state as TrasladosError).message, onRetry: onRecargar);
    }
    if (state is! TrasladosLoaded) return const AppListSkeleton();

    return RefreshIndicator(
      onRefresh: () async => onRecargar(),
      child: traslados.isEmpty
          ? AppEmptyState(
              icon: Icons.history_outlined,
              title: 'No hay servicios',
              message: filtro == null
                  ? 'No se encontraron servicios en el rango de fechas seleccionado'
                  : 'No hay servicios con estado: ${filtro!.label}',
            )
          : ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSizes.paddingMedium),
              itemCount: traslados.length,
              itemBuilder: (BuildContext context, int i) => TrasladoCard(
                traslado: traslados[i],
                onTap: () => context.push('/servicios/${traslados[i].id}'),
              ),
            ),
    );
  }
}
