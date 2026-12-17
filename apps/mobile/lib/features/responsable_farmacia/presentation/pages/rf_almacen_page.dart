import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/jefatura/jefatura_chips_filtro.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/layouts/app_cabecera.dart';
import '../../../../core/widgets/modo/selector_modo.dart';
import '../../../../core/widgets/states/app_empty_state.dart';
import '../cubit/rf_almacen_cubit.dart';
import '../utils/rf_linea_stock.dart';
import '../widgets/rf_entrada_sheet.dart';
import '../widgets/rf_lote_card.dart';
import '../widgets/rf_movimientos_lista.dart';

/// Almacén sanitario: lotes por producto con búsqueda, filtro por categoría, entradas, bajas y transferencias
class RfAlmacenPage extends StatelessWidget {
  const RfAlmacenPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<RfAlmacenCubit>(
      create: (_) => getIt<RfAlmacenCubit>()..cargar(),
      child: const _RfAlmacenView(),
    );
  }
}

class _RfAlmacenView extends StatelessWidget {
  const _RfAlmacenView();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RfAlmacenCubit, RfAlmacenState>(
      builder: (BuildContext context, RfAlmacenState state) {
        final RfAlmacenCubit cubit = context.read<RfAlmacenCubit>();
        final bool listo = state.carga == CargaJefatura.listo;
        return ColoredBox(
          color: AppColors.surface,
          child: Column(
            children: <Widget>[
              AppCabecera(
                titulo: 'Almacén',
                mostrarAtras: false,
                acciones: <Widget>[
                  _BotonEntrada(onPressed: listo ? () => mostrarEntradaSheet(context) : null),
                  const SizedBox(width: 8),
                  const SelectorModoChip(),
                ],
                inferior: _FiltrosAlmacen(state: state),
              ),
              Expanded(
                child: JefaturaCargaView(
                  carga: state.carga,
                  error: state.error,
                  onReintentar: cubit.cargar,
                  child: RefreshIndicator(
                    onRefresh: cubit.cargar,
                    color: AppColors.primary,
                    child: _Lista(lineas: state.visibles, movimientos: state.movimientos),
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

class _BotonEntrada extends StatelessWidget {
  const _BotonEntrada({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.add_rounded, size: 18),
      label: const Text('Entrada'),
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}

/// Buscador "producto o lote" y chips de categoría
class _FiltrosAlmacen extends StatelessWidget {
  const _FiltrosAlmacen({required this.state});

  final RfAlmacenState state;

  @override
  Widget build(BuildContext context) {
    final RfAlmacenCubit cubit = context.read<RfAlmacenCubit>();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: TextField(
            onChanged: cubit.buscar,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Buscar producto, lote o CN...',
              prefixIcon: const Icon(Icons.search_rounded, color: AppColors.onSurfaceMuted),
              isDense: true,
              filled: true,
              fillColor: AppColors.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.outline),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.outline),
              ),
            ),
          ),
        ),
        JefaturaChipsFiltro<RfFiltroAlmacen>(
          opciones: RfFiltroAlmacen.values,
          seleccionado: state.filtro,
          etiqueta: (RfFiltroAlmacen f) => f.etiqueta,
          onSeleccionar: cubit.filtrar,
        ),
      ],
    );
  }
}

class _Lista extends StatelessWidget {
  const _Lista({required this.lineas, required this.movimientos});

  final List<RfLineaStock> lineas;
  final List<MovimientoAlmacenEntity> movimientos;

  @override
  Widget build(BuildContext context) {
    // Último elemento: el registro de movimientos
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: lineas.length + 1,
      separatorBuilder: (_, int i) => SizedBox(height: i < lineas.length - 1 ? 10 : 20),
      itemBuilder: (BuildContext context, int i) {
        if (i < lineas.length) {
          return RfLoteCard(linea: lineas[i]);
        }
        return Column(
          children: <Widget>[
            if (lineas.isEmpty)
              const AppEmptyState(icon: Icons.inventory_2_outlined, title: 'No hay material que mostrar'),
            RfMovimientosSeccion(movimientos: movimientos),
          ],
        );
      },
    );
  }
}
