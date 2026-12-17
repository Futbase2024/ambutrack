import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../../../../core/widgets/modo/selector_modo.dart';
import '../../../../core/widgets/states/app_empty_state.dart';
import '../cubit/jm_incidencias_cubit.dart';
import '../utils/jm_formato.dart';
import '../utils/jm_resumen_flota.dart';
import '../widgets/jm_incidencia_card.dart';
import '../widgets/jm_segmentos.dart';

/// Incidencias de vehículo por segmento: Abiertas · En taller · Resueltas.
///
/// [rutaDetalle] = raíz de la ficha (`<rutaDetalle>/<id>`): la del jefe o la del modo Mecánico.
class JmIncidenciasPage extends StatelessWidget {
  const JmIncidenciasPage({super.key, this.rutaDetalle = '/jefe-mantenimiento/incidencias'});

  final String rutaDetalle;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<JmIncidenciasCubit>(
      create: (_) => getIt<JmIncidenciasCubit>()..cargar(),
      child: _JmIncidenciasView(rutaDetalle: rutaDetalle),
    );
  }
}

class _JmIncidenciasView extends StatelessWidget {
  const _JmIncidenciasView({required this.rutaDetalle});

  final String rutaDetalle;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<JmIncidenciasCubit, JmIncidenciasState>(
      builder: (BuildContext context, JmIncidenciasState state) {
        final JmIncidenciasCubit cubit = context.read<JmIncidenciasCubit>();
        return ColoredBox(
          color: AppColors.surface,
          child: Column(
            children: <Widget>[
              AppCabecera(
                titulo: 'Incidencias',
                subtitulo: state.carga == CargaJefatura.listo
                    ? '${state.contar(SegmentoIncidencias.abiertas)} abiertas'
                    : null,
                mostrarAtras: false,
                acciones: const <Widget>[SelectorModoChip()],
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
                    child: _Lista(items: state.visibles, segmento: state.segmento, rutaDetalle: rutaDetalle),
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

class _Segmentos extends StatelessWidget {
  const _Segmentos({required this.state, required this.onElegir});

  final JmIncidenciasState state;
  final ValueChanged<SegmentoIncidencias> onElegir;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: JmSegmentos<SegmentoIncidencias>(
        opciones: <JmSegmento<SegmentoIncidencias>>[
          for (final SegmentoIncidencias s in SegmentoIncidencias.values)
            JmSegmento<SegmentoIncidencias>(valor: s, etiqueta: s.etiqueta, cantidad: state.contar(s)),
        ],
        elegido: state.segmento,
        onElegir: onElegir,
      ),
    );
  }
}

class _Lista extends StatelessWidget {
  const _Lista({required this.items, required this.segmento, required this.rutaDetalle});

  final List<JmIncidenciaConVehiculo> items;
  final SegmentoIncidencias segmento;
  final String rutaDetalle;

  Future<void> _abrir(BuildContext context, String id) async {
    await context.push<void>('$rutaDetalle/$id');
    if (context.mounted) {
      await context.read<JmIncidenciasCubit>().cargar();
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
            icon: segmento == SegmentoIncidencias.resueltas
                ? Icons.history_rounded
                : Icons.check_circle_outline_rounded,
            title: 'Sin incidencias ${segmento.etiqueta.toLowerCase()}',
            message: segmento == SegmentoIncidencias.resueltas
                ? 'Aquí aparecerán las incidencias resueltas y cerradas.'
                : 'Toda la flota está en orden en este apartado.',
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
          JmIncidenciaCard(item: items[i], onTap: () => _abrir(context, items[i].incidencia.id)),
    );
  }
}
