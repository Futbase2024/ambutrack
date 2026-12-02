import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_sizes.dart';
import '../bloc/caducidades_bloc.dart';
import '../bloc/caducidades_event.dart';
import '../pages/detalle_caducidad_page.dart';
import 'caducidad_card.dart';
import 'caducidades_dialogos.dart';
import 'caducidades_empty_state.dart';
import 'caducidades_stats_header.dart';

/// Vista con las caducidades cargadas: estadísticas, filtros y lista
class CaducidadesLoadedView extends StatelessWidget {
  const CaducidadesLoadedView({
    super.key,
    required this.items,
    required this.totalItems,
    required this.itemsOk,
    required this.itemsProximos,
    required this.itemsCriticos,
    required this.itemsCaducados,
    required this.filtroActual,
    required this.vehiculoId,
  });

  final List<StockVehiculoEntity> items;
  final int totalItems;
  final int itemsOk;
  final int itemsProximos;
  final int itemsCriticos;
  final int itemsCaducados;
  final String? filtroActual;
  final String vehiculoId;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Header con estadísticas y filtros
        CaducidadesStatsHeader(
          totalItems: totalItems,
          itemsOk: itemsOk,
          itemsProximos: itemsProximos,
          itemsCriticos: itemsCriticos,
          itemsCaducados: itemsCaducados,
          filtroActual: filtroActual,
          onFiltroChanged: (filtro) {
            context.read<CaducidadesBloc>().add(CaducidadesEvent.filtrarPorEstado(filtro: filtro));
          },
        ),
        Expanded(
          child: items.isEmpty
              ? CaducidadesEmptyState(
                  mensaje: filtroActual != null ? 'No hay items en este estado' : 'No hay items con caducidad',
                )
              : _CaducidadesLista(items: items, vehiculoId: vehiculoId),
        ),
      ],
    );
  }
}

/// Lista de items con pull-to-refresh
class _CaducidadesLista extends StatelessWidget {
  const _CaducidadesLista({required this.items, required this.vehiculoId});

  final List<StockVehiculoEntity> items;
  final String vehiculoId;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async {
        context.read<CaducidadesBloc>().add(const CaducidadesEvent.refrescar());
      },
      child: ListView.builder(
        itemCount: items.length,
        padding: const EdgeInsets.symmetric(vertical: AppSizes.paddingSmall),
        itemBuilder: (context, index) {
          final StockVehiculoEntity item = items[index];
          return CaducidadCard(
            item: item,
            onTap: () => _abrirDetalle(context, item),
            onSolicitarReposicion: () => mostrarDialogoSolicitudReposicion(
              context,
              item: item,
              vehiculoId: vehiculoId,
            ),
            onRegistrarIncidencia: () => mostrarDialogoRegistrarIncidencia(
              context,
              item: item,
              vehiculoId: vehiculoId,
            ),
          );
        },
      ),
    );
  }

  void _abrirDetalle(BuildContext context, StockVehiculoEntity item) {
    // Capturar el BLoC antes de navegar
    final CaducidadesBloc caducidadesBloc = context.read<CaducidadesBloc>();

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: caducidadesBloc,
          child: DetalleCaducidadPage(item: item, vehiculoId: vehiculoId),
        ),
      ),
    );
  }
}
