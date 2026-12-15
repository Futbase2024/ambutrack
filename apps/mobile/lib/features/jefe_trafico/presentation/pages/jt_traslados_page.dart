import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../../../../core/widgets/modo/selector_modo.dart';
import '../../../../core/widgets/states/app_empty_state.dart';
import '../../routes/jt_rutas.dart';
import '../cubit/jt_traslados_cubit.dart';
import '../utils/jt_formato.dart';
import '../widgets/jt_traslado_card.dart';
import '../widgets/jt_traslados_filtros.dart';

/// Traslados del día con filtro por estado y búsqueda
class JtTrasladosPage extends StatelessWidget {
  const JtTrasladosPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<JtTrasladosCubit>(
      create: (_) => getIt<JtTrasladosCubit>()..cargar(),
      child: const _JtTrasladosView(),
    );
  }
}

class _JtTrasladosView extends StatelessWidget {
  const _JtTrasladosView();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<JtTrasladosCubit, JtTrasladosState>(
      builder: (BuildContext context, JtTrasladosState state) {
        final JtTrasladosCubit cubit = context.read<JtTrasladosCubit>();
        return ColoredBox(
          color: AppColors.surface,
          child: Column(
            children: <Widget>[
              AppCabecera(
                titulo: 'Traslados',
                subtitulo: state.carga == CargaJefatura.listo ? '${state.traslados.length} en el día' : null,
                mostrarAtras: false,
                acciones: const <Widget>[SelectorModoChip()],
                inferior: JtTrasladosFiltros(state: state),
              ),
              Expanded(
                child: JefaturaCargaView(
                  carga: state.carga,
                  error: state.error,
                  onReintentar: cubit.cargar,
                  child: RefreshIndicator(
                    onRefresh: cubit.cargar,
                    color: AppColors.primary,
                    child: _Lista(state: state),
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
  const _Lista({required this.state});

  final JtTrasladosState state;

  Future<void> _abrir(BuildContext context, String id) async {
    await context.push<void>(JtRutas.traslado(id));
    if (context.mounted) {
      await context.read<JtTrasladosCubit>().cargar();
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<TrasladoEntity> items = state.visibles;
    if (items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const <Widget>[
          SizedBox(height: 48),
          AppEmptyState(
            icon: Icons.event_available_rounded,
            title: 'Sin traslados',
            message: 'No hay traslados con esos filtros.',
          ),
        ],
      );
    }
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (BuildContext context, int i) => JtTrasladoCard(
        traslado: items[i],
        vehiculo: vehiculoTraslado(items[i], state.etiquetas),
        conductor: conductorTraslado(items[i], state.nombres),
        onTap: () => _abrir(context, items[i].id),
      ),
    );
  }
}
