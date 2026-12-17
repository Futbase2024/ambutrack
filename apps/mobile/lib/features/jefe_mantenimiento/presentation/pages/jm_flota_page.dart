import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../../../../core/widgets/modo/selector_modo.dart';
import '../../../../core/widgets/states/app_empty_state.dart';
import '../cubit/jm_flota_cubit.dart';
import '../widgets/jm_boton_planificar.dart';
import '../widgets/jm_flota_filtros.dart';
import '../widgets/jm_vehiculo_card.dart';

/// Lista de la flota con buscador
class JmFlotaPage extends StatelessWidget {
  const JmFlotaPage({super.key, this.filtro, this.marca});

  /// Filtro de estado pedido al llegar (indicadores del Inicio: `?estado=`)
  final FiltroFlota? filtro;

  /// Marca de la petición (`?t=`): distingue dos peticiones seguidas del mismo filtro
  final String? marca;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<JmFlotaCubit>(
      create: (_) => getIt<JmFlotaCubit>()..cargar(),
      child: _JmFlotaView(filtro: filtro, marca: marca),
    );
  }
}

class _JmFlotaView extends StatefulWidget {
  const _JmFlotaView({required this.filtro, required this.marca});

  final FiltroFlota? filtro;
  final String? marca;

  @override
  State<_JmFlotaView> createState() => _JmFlotaViewState();
}

class _JmFlotaViewState extends State<_JmFlotaView> {
  @override
  void initState() {
    super.initState();
    _aplicarFiltro();
  }

  @override
  void didUpdateWidget(_JmFlotaView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // La pestaña se conserva viva: al volver desde el Inicio con otro filtro hay que aplicarlo
    if (widget.filtro != oldWidget.filtro || widget.marca != oldWidget.marca) {
      _aplicarFiltro();
    }
  }

  void _aplicarFiltro() {
    final FiltroFlota? f = widget.filtro;
    if (f != null) {
      context.read<JmFlotaCubit>().filtrar(f);
    }
  }

  @override
  Widget build(BuildContext context) {
    final JmFlotaCubit cubit = context.read<JmFlotaCubit>();
    return ColoredBox(
      color: AppColors.surface,
      child: Column(
        children: <Widget>[
          BlocSelector<JmFlotaCubit, JmFlotaState, int>(
            selector: (JmFlotaState s) => s.vehiculos.length,
            builder: (BuildContext context, int total) => AppCabecera(
              titulo: 'Flota',
              subtitulo: total == 0 ? null : '$total unidades',
              mostrarAtras: false,
              acciones: const <Widget>[
                JmBotonPlanificar(compactoConSelector: true),
                SizedBox(width: 8),
                SelectorModoChip(),
              ],
              inferior: const JmFlotaFiltros(),
            ),
          ),
          Expanded(
            child: BlocBuilder<JmFlotaCubit, JmFlotaState>(
              builder: (BuildContext context, JmFlotaState state) => JefaturaCargaView(
                carga: state.carga,
                error: state.error,
                onReintentar: cubit.cargar,
                child: RefreshIndicator(
                  onRefresh: cubit.cargar,
                  color: AppColors.primary,
                  child: _Lista(vehiculos: state.visibles, abiertas: state.abiertasPorVehiculo),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Lista extends StatelessWidget {
  const _Lista({required this.vehiculos, required this.abiertas});

  final List<VehiculoEntity> vehiculos;
  final Map<String, int> abiertas;

  Future<void> _abrir(BuildContext context, String id) async {
    await context.push<void>('/jefe-mantenimiento/flota/$id');
    if (context.mounted) {
      await context.read<JmFlotaCubit>().cargar();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (vehiculos.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const <Widget>[
          SizedBox(height: 48),
          AppEmptyState(
            icon: Icons.airport_shuttle_outlined,
            title: 'No hay vehículos',
            message: 'Prueba con otra búsqueda o cambia el filtro de estado.',
          ),
        ],
      );
    }
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      itemCount: vehiculos.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (BuildContext context, int i) => JmVehiculoCard(
        vehiculo: vehiculos[i],
        incidenciasAbiertas: abiertas[vehiculos[i].id] ?? 0,
        onTap: () => _abrir(context, vehiculos[i].id),
      ),
    );
  }
}
