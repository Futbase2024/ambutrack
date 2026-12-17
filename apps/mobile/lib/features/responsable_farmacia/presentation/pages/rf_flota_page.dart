import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/jefatura/jefatura_chips_filtro.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../../../../core/widgets/modo/selector_modo.dart';
import '../../../../core/widgets/states/app_empty_state.dart';
import '../../../its/presentation/widgets/its_boton_flota.dart';
import '../../../its/routes/its_routes.dart';
import '../../routes/responsable_farmacia_routes.dart';
import '../cubit/rf_flota_cubit.dart';
import '../utils/rf_estado_vehiculo.dart';
import '../widgets/rf_flota_card.dart';

/// Flota del modo farmacia: dotación, oxígeno e ITS de cada vehículo; cada tarjeta abre su ficha sanitaria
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
    return BlocBuilder<RfFlotaCubit, RfFlotaState>(
      builder: (BuildContext context, RfFlotaState state) {
        final int total = state.vehiculos.length;
        return ColoredBox(
          color: AppColors.surface,
          child: Column(
            children: <Widget>[
              AppCabecera(
                titulo: 'Flota',
                subtitulo: total == 0 ? null : (total == 1 ? '1 vehículo' : '$total vehículos'),
                mostrarAtras: false,
                acciones: const <Widget>[ItsBotonFlota(rutaIts: rutaItsFarmacia), SelectorModoChip()],
                inferior: JefaturaChipsFiltro<RfFiltroFlota>(
                  opciones: RfFiltroFlota.values,
                  seleccionado: state.filtro,
                  etiqueta: (RfFiltroFlota f) => f.etiqueta,
                  onSeleccionar: cubit.filtrar,
                ),
              ),
              Expanded(
                child: JefaturaCargaView(
                  carga: state.carga,
                  error: state.error,
                  onReintentar: cubit.cargar,
                  child: RefreshIndicator(
                    onRefresh: cubit.cargar,
                    color: AppColors.primary,
                    child: _Lista(estados: state.visibles),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Lista extends StatelessWidget {
  const _Lista({required this.estados});

  final List<RfEstadoVehiculo> estados;

  @override
  Widget build(BuildContext context) {
    if (estados.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const <Widget>[
          SizedBox(height: 48),
          AppEmptyState(icon: Icons.airport_shuttle_outlined, title: 'No hay vehículos que mostrar'),
        ],
      );
    }
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: estados.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (BuildContext context, int i) => RfFlotaCard(
        estado: estados[i],
        onTap: () => context.push<void>('$rutaFlotaFarmacia/${estados[i].vehiculo.id}'),
      ),
    );
  }
}
