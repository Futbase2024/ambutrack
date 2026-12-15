import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/jefatura/jefatura_vehiculo_tile.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../../../../core/widgets/modo/selector_modo.dart';
import '../../../../core/widgets/states/app_empty_state.dart';
import '../../../its/presentation/widgets/its_boton_flota.dart';
import '../../../its/routes/its_routes.dart';
import '../cubit/jm_flota_cubit.dart';
import '../widgets/jm_boton_planificar.dart';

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
          BlocSelector<JmFlotaCubit, JmFlotaState, int>(
            selector: (JmFlotaState s) => s.vehiculos.length,
            builder: (BuildContext context, int total) => AppCabecera(
              titulo: 'Flota',
              subtitulo: total == 0 ? null : '$total unidades',
              mostrarAtras: false,
              acciones: const <Widget>[
                ItsBotonFlota(rutaIts: rutaItsJefeMantenimiento),
                JmBotonPlanificar(),
                SelectorModoChip(),
              ],
              inferior: _Filtros(onBuscar: cubit.buscar),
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

  static List<AppBadgeEstilo> _avisos(int abiertas) => abiertas == 0
      ? const <AppBadgeEstilo>[]
      : <AppBadgeEstilo>[AppBadgeEstilo.aviso('$abiertas incidencia${abiertas == 1 ? '' : 's'}')];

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
      separatorBuilder: (_, _) => const JefaturaDivisor(),
      itemBuilder: (BuildContext context, int i) => JefaturaVehiculoTile(
        vehiculo: vehiculos[i],
        avisos: _avisos(abiertas[vehiculos[i].id] ?? 0),
        onTap: () => _abrir(context, vehiculos[i].id),
      ),
    );
  }
}

/// Buscador + chips de estado
class _Filtros extends StatelessWidget {
  const _Filtros({required this.onBuscar});

  final ValueChanged<String> onBuscar;

  @override
  Widget build(BuildContext context) {
    final FiltroFlota filtro = context.select((JmFlotaCubit c) => c.state.filtro);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Column(
        children: <Widget>[
          TextField(
            onChanged: onBuscar,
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
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                for (final FiltroFlota f in FiltroFlota.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(f.etiqueta),
                      selected: f == filtro,
                      selectedColor: AppColors.primarySoft,
                      onSelected: (_) => context.read<JmFlotaCubit>().filtrar(f),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
