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
import '../../../jefe_mantenimiento/presentation/widgets/jm_segmentos.dart';
import '../cubit/taller_ordenes_cubit.dart';
import '../utils/taller_formato.dart';
import '../widgets/taller_orden_card.dart';

/// Órdenes de reparación por segmento: En curso · Repuestos · Finalizadas · Cerradas.
///
/// [embebida] = raíz de una pestaña (sin flecha atrás y con el selector de modo).
class TallerOrdenesPage extends StatelessWidget {
  const TallerOrdenesPage({super.key, this.embebida = false, this.soloMias = false, this.segmento});

  final bool embebida;
  final bool soloMias;
  final SegmentoOrdenes? segmento;

  @override
  Widget build(BuildContext context) {
    final Widget vista = BlocProvider<TallerOrdenesCubit>(
      create: (_) =>
          getIt<TallerOrdenesCubit>()
            ..iniciar(usuarioId: usuarioTallerId(context), soloMias: soloMias, segmento: segmento),
      child: _TallerOrdenesView(embebida: embebida),
    );
    if (embebida) {
      return vista;
    }
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(top: false, child: vista),
    );
  }
}

class _TallerOrdenesView extends StatelessWidget {
  const _TallerOrdenesView({required this.embebida});

  final bool embebida;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TallerOrdenesCubit, TallerOrdenesState>(
      builder: (BuildContext context, TallerOrdenesState state) {
        final TallerOrdenesCubit cubit = context.read<TallerOrdenesCubit>();
        return ColoredBox(
          color: AppColors.surface,
          child: Column(
            children: <Widget>[
              AppCabecera(
                titulo: 'Órdenes de taller',
                subtitulo: state.carga == CargaJefatura.listo
                    ? '${state.contar(SegmentoOrdenes.activas)} en curso'
                    : null,
                mostrarAtras: !embebida,
                acciones: <Widget>[
                  _FiltroMias(activo: state.soloMias, onTap: cubit.alternarSoloMias),
                  if (embebida) const SelectorModoChip(),
                ],
                inferior: _Segmentos(state: state, onElegir: cubit.elegirSegmento),
              ),
              Expanded(
                child: JefaturaCargaView(
                  carga: state.carga,
                  error: state.error,
                  onReintentar: cubit.cargar,
                  child: RefreshIndicator(
                    onRefresh: cubit.cargar,
                    color: AppColors.primary,
                    child: _Lista(items: state.visibles, segmento: state.segmento),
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

class _FiltroMias extends StatelessWidget {
  const _FiltroMias({required this.activo, required this.onTap});

  final bool activo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: activo ? 'Ver todas las órdenes' : 'Ver solo las mías',
      onPressed: onTap,
      icon: Icon(
        activo ? Icons.person_rounded : Icons.groups_rounded,
        color: activo ? AppColors.primary : AppColors.textSecondaryLight,
      ),
    );
  }
}

class _Segmentos extends StatelessWidget {
  const _Segmentos({required this.state, required this.onElegir});

  final TallerOrdenesState state;
  final ValueChanged<SegmentoOrdenes> onElegir;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: JmSegmentos<SegmentoOrdenes>(
        opciones: <JmSegmento<SegmentoOrdenes>>[
          for (final SegmentoOrdenes s in SegmentoOrdenes.values)
            JmSegmento<SegmentoOrdenes>(valor: s, etiqueta: s.etiqueta, cantidad: state.contar(s)),
        ],
        elegido: state.segmento,
        onElegir: onElegir,
      ),
    );
  }
}

class _Lista extends StatelessWidget {
  const _Lista({required this.items, required this.segmento});

  final List<OrdenReparacionEntity> items;
  final SegmentoOrdenes segmento;

  Future<void> _abrir(BuildContext context, String id) async {
    await context.push<void>(rutaOrdenTaller(id));
    if (context.mounted) {
      await context.read<TallerOrdenesCubit>().cargar();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: <Widget>[
          const SizedBox(height: 48),
          AppEmptyState(
            icon: segmento == SegmentoOrdenes.cerradas ? Icons.history_rounded : Icons.build_circle_outlined,
            title: 'Sin órdenes ${segmento.etiqueta.toLowerCase()}',
            message: segmento == SegmentoOrdenes.cerradas
                ? 'Aquí aparecerán las órdenes cerradas y anuladas.'
                : 'No hay órdenes de reparación en este apartado.',
          ),
        ],
      );
    }
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (BuildContext context, int i) =>
          TallerOrdenCard(orden: items[i], onTap: () => _abrir(context, items[i].id)),
    );
  }
}
