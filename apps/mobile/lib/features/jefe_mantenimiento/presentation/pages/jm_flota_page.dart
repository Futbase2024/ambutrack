import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../../../../core/widgets/modo/selector_modo.dart';
import '../../../../core/widgets/states/app_empty_state.dart';
import '../cubit/jm_flota_cubit.dart';
import '../widgets/jm_comunes.dart';
import '../widgets/jm_tiles.dart';

/// Lista de la flota con buscador
class JmFlotaPage extends StatelessWidget {
  const JmFlotaPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<JmFlotaCubit>(create: (_) => getIt<JmFlotaCubit>()..cargar(), child: const _JmFlotaView());
  }
}

class _JmFlotaView extends StatelessWidget {
  const _JmFlotaView();

  @override
  Widget build(BuildContext context) {
    final JmFlotaCubit cubit = context.read<JmFlotaCubit>();
    return ColoredBox(
      color: AppColors.surface,
      child: Column(
        children: <Widget>[
          AppCabecera(
            titulo: 'Flota',
            mostrarAtras: false,
            acciones: const <Widget>[SelectorModoChip()],
            inferior: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: TextField(
                onChanged: cubit.buscar,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Buscar por indicativo, matrícula o tipo',
                  prefixIcon: const Icon(Icons.search_rounded),
                  isDense: true,
                  filled: true,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
            ),
          ),
          Expanded(
            child: BlocBuilder<JmFlotaCubit, JmFlotaState>(
              builder: (BuildContext context, JmFlotaState state) => JmCargaView(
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
          AppEmptyState(icon: Icons.airport_shuttle_outlined, title: 'No hay vehículos'),
        ],
      );
    }
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: vehiculos.length,
      separatorBuilder: (_, _) => const JmDivisor(),
      itemBuilder: (BuildContext context, int i) => JmVehiculoTile(
        vehiculo: vehiculos[i],
        abiertas: abiertas[vehiculos[i].id] ?? 0,
        onTap: () => _abrir(context, vehiculos[i].id),
      ),
    );
  }
}
