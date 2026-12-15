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
import '../../../its/presentation/utils/its_formato.dart';
import '../../../its/presentation/widgets/its_boton_flota.dart';
import '../../../its/routes/its_routes.dart';
import '../../routes/responsable_farmacia_routes.dart';
import '../cubit/rf_flota_cubit.dart';

/// Flota del modo farmacia: vehículos con su ITS; cada uno abre su ficha sanitaria (dotación, lotes, ITS)
class RfFlotaPage extends StatelessWidget {
  const RfFlotaPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<RfFlotaCubit>(create: (_) => getIt<RfFlotaCubit>()..cargar(), child: const _RfFlotaView());
  }
}

class _RfFlotaView extends StatelessWidget {
  const _RfFlotaView();

  @override
  Widget build(BuildContext context) {
    final RfFlotaCubit cubit = context.read<RfFlotaCubit>();
    final int total = context.select((RfFlotaCubit c) => c.state.vehiculos.length);
    return ColoredBox(
      color: AppColors.surface,
      child: Column(
        children: <Widget>[
          AppCabecera(
            titulo: 'Flota',
            subtitulo: total == 0 ? null : '$total unidades',
            mostrarAtras: false,
            acciones: const <Widget>[
              ItsBotonFlota(rutaIts: rutaItsFarmacia),
              SelectorModoChip(),
            ],
            inferior: _Buscador(onBuscar: cubit.buscar),
          ),
          Expanded(
            child: BlocBuilder<RfFlotaCubit, RfFlotaState>(
              builder: (BuildContext context, RfFlotaState state) => JefaturaCargaView(
                carga: state.carga,
                error: state.error,
                onReintentar: cubit.cargar,
                child: RefreshIndicator(
                  onRefresh: cubit.cargar,
                  color: AppColors.primary,
                  child: _Lista(vehiculos: state.visibles, its: state.its),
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
  const _Lista({required this.vehiculos, required this.its});

  final List<VehiculoEntity> vehiculos;
  final Map<String, ItsEstadoVehiculoEntity> its;

  List<AppBadgeEstilo> _avisos(String vehiculoId) {
    final ItsEstadoVehiculoEntity? e = its[vehiculoId];
    if (e == null || e.estado == ItsEstado.vigente) {
      return const <AppBadgeEstilo>[];
    }
    return <AppBadgeEstilo>[estiloEstadoIts(e.estado, dias: e.diasRestantes)];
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
        avisos: _avisos(vehiculos[i].id),
        onTap: () => context.push<void>('$rutaFlotaFarmacia/${vehiculos[i].id}'),
      ),
    );
  }
}

class _Buscador extends StatelessWidget {
  const _Buscador({required this.onBuscar});

  final ValueChanged<String> onBuscar;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: TextField(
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
    );
  }
}
