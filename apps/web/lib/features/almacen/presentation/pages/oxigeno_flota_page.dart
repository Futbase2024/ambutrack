import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_typography.dart';
import 'package:ambutrack_web/features/almacen/domain/repositories/reposicion_repository.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/oxigeno_flota_cubit.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/oxigeno/oxigeno_vehiculo_card.dart';
import 'package:ambutrack_web/features/vehiculos/ficha/presentation/widgets/ficha_comunes.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Niveles de oxígeno de toda la flota (`/almacen/oxigeno`), para farmacia y material
class OxigenoFlotaPage extends StatelessWidget {
  const OxigenoFlotaPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: BlocProvider<OxigenoFlotaCubit>(
        create: (BuildContext _) => OxigenoFlotaCubit(getIt<ReposicionRepository>())..cargar(),
        child: const Scaffold(
          backgroundColor: AppColors.surfacePage,
          body: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _Cabecera(),
                SizedBox(height: 16),
                _Kpis(),
                _Filtros(),
                SizedBox(height: 16),
                Expanded(child: _Lista()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Cabecera extends StatelessWidget {
  const _Cabecera();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Oxígeno de la flota', style: AppTypography.pageTitle),
              const SizedBox(height: 4),
              Text(
                'Último nivel que marca la tripulación desde la app móvil. '
                'Las botellas al umbral de la empresa o por debajo se piden a farmacia automáticamente.',
                style: AppTypography.tableCell.copyWith(color: AppColors.onSurfaceMuted),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Actualizar',
          icon: const Icon(Icons.refresh, color: AppColors.primary),
          onPressed: () => context.read<OxigenoFlotaCubit>().cargar(),
        ),
      ],
    );
  }
}

class _Kpis extends StatelessWidget {
  const _Kpis();

  @override
  Widget build(BuildContext context) {
    final OxigenoFlotaState s = context.watch<OxigenoFlotaCubit>().state;
    return FichaKpiRow(
      kpis: <FichaKpi>[
        FichaKpi(label: 'Vehículos', value: '${s.totalVehiculos}'),
        FichaKpi(label: 'Botellas', value: '${s.botellas.length}'),
        FichaKpi(label: 'Bajas', value: '${s.contar(FiltroOxigeno.bajas)}', color: AppColors.error),
        FichaKpi(label: 'En aviso', value: '${s.contar(FiltroOxigeno.medias)}', color: AppColors.warning),
        FichaKpi(label: 'Sin lectura', value: '${s.contar(FiltroOxigeno.sinLectura)}'),
      ],
    );
  }
}

class _Filtros extends StatelessWidget {
  const _Filtros();

  @override
  Widget build(BuildContext context) {
    final OxigenoFlotaCubit cubit = context.read<OxigenoFlotaCubit>();
    final FiltroOxigeno filtro = context.select((OxigenoFlotaCubit c) => c.state.filtro);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        for (final FiltroOxigeno f in FiltroOxigeno.values)
          ChoiceChip(
            label: Text(f.label),
            selected: filtro == f,
            selectedColor: AppColors.primarySoft,
            onSelected: (_) => cubit.cambiarFiltro(f),
          ),
        const SizedBox(width: 8),
        SizedBox(
          width: 260,
          child: TextField(
            onChanged: cubit.buscar,
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(
              isDense: true,
              prefixIcon: Icon(Icons.search, size: 20),
              hintText: 'Buscar matrícula o nº interno',
              border: OutlineInputBorder(),
            ),
          ),
        ),
      ],
    );
  }
}

class _Lista extends StatelessWidget {
  const _Lista();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<OxigenoFlotaCubit, OxigenoFlotaState>(
      builder: (BuildContext context, OxigenoFlotaState state) {
        if (state.cargando && state.botellas.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        final String? error = state.error;
        if (error != null) {
          return Center(child: Text(error, style: AppTypography.body.copyWith(color: AppColors.error)));
        }
        final List<VehiculoOxigeno> vehiculos = state.vehiculos;
        if (vehiculos.isEmpty) {
          return Center(
            child: Text(
              state.filtro == FiltroOxigeno.bajas ? 'Ninguna botella está baja' : 'No hay botellas que mostrar',
              style: AppTypography.body.copyWith(color: AppColors.onSurfaceMuted),
            ),
          );
        }
        return ListView.separated(
          itemCount: vehiculos.length,
          separatorBuilder: (BuildContext _, int _) => const SizedBox(height: 12),
          itemBuilder: (BuildContext _, int i) => OxigenoVehiculoCard(vehiculo: vehiculos[i]),
        );
      },
    );
  }
}
