import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/states/states.dart';
import '../cubit/pedido_material_cubit.dart';
import 'pedido_producto_fila.dart';

/// Pestaña "Del vehículo": dotación con faltas y caducados primero
class PedidoDotacionLista extends StatelessWidget {
  const PedidoDotacionLista({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PedidoMaterialCubit, PedidoMaterialState>(
      builder: (BuildContext context, PedidoMaterialState state) {
        final PedidoMaterialCubit cubit = context.read<PedidoMaterialCubit>();
        final String? error = state.error;
        if (state.cargando) {
          return const AppListSkeleton();
        }
        if (error != null) {
          return AppErrorState(title: 'Error', message: error, onRetry: cubit.cargar);
        }
        final List<ProductoDotacion> lista = state.dotacionFiltrada;
        if (lista.isEmpty) {
          return AppEmptyState(
            icon: Icons.inventory_2_outlined,
            title: state.busqueda.isEmpty ? 'Sin dotación' : 'Sin resultados',
            message: state.busqueda.isEmpty
                ? 'Este vehículo no tiene material asignado. Búscalo en la pestaña Catálogo.'
                : 'No hay material del vehículo con ese nombre. Prueba en la pestaña Catálogo.',
          );
        }
        return RefreshIndicator(
          onRefresh: cubit.cargar,
          child: ListView.builder(
            padding: const EdgeInsets.only(bottom: 24),
            itemCount: lista.length,
            itemBuilder: (BuildContext context, int i) => _FilaDotacion(producto: lista[i]),
          ),
        );
      },
    );
  }
}

class _FilaDotacion extends StatelessWidget {
  const _FilaDotacion({required this.producto});

  final ProductoDotacion producto;

  @override
  Widget build(BuildContext context) {
    final ProductoDotacion p = producto;
    final int cantidad = context.select((PedidoMaterialCubit c) => c.state.cantidadDe(p.productoId));
    final String minimo = p.minima > 0 ? ' de ${p.minima}' : '';
    return PedidoProductoFila(
      nombre: p.nombre,
      detalle: 'En el vehículo: ${p.actual}$minimo${p.categoria == null ? '' : ' · ${p.categoria}'}',
      aviso: p.caducado ? 'Caducado' : (p.faltan > 0 ? 'Faltan ${p.faltan}' : null),
      cantidad: cantidad,
      cantidadInicial: p.faltan > 0 ? p.faltan : 1,
      onCantidad: (int n) => context.read<PedidoMaterialCubit>().fijarCantidad(
        productoId: p.productoId,
        nombre: p.nombre,
        cantidad: n,
        causa: p.causaSugerida,
      ),
    );
  }
}

/// Pestaña "Catálogo": todos los productos activos (se carga al abrirla)
class PedidoCatalogoLista extends StatefulWidget {
  const PedidoCatalogoLista({super.key});

  @override
  State<PedidoCatalogoLista> createState() => _PedidoCatalogoListaState();
}

class _PedidoCatalogoListaState extends State<PedidoCatalogoLista> {
  @override
  void initState() {
    super.initState();
    context.read<PedidoMaterialCubit>().cargarCatalogo();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PedidoMaterialCubit, PedidoMaterialState>(
      builder: (BuildContext context, PedidoMaterialState state) {
        final String? error = state.errorCatalogo;
        if (state.catalogo == null && error == null) {
          return const AppListSkeleton();
        }
        if (error != null) {
          return AppErrorState(
            title: 'Error',
            message: error,
            onRetry: context.read<PedidoMaterialCubit>().cargarCatalogo,
          );
        }
        final List<ProductoCatalogoEntity> lista = state.catalogoFiltrado;
        if (lista.isEmpty) {
          return const AppEmptyState(
            icon: Icons.search_off,
            title: 'Sin resultados',
            message: 'No hay ningún producto activo con ese nombre.',
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.only(bottom: 24),
          itemCount: lista.length,
          itemBuilder: (BuildContext context, int i) => _FilaCatalogo(producto: lista[i]),
        );
      },
    );
  }
}

class _FilaCatalogo extends StatelessWidget {
  const _FilaCatalogo({required this.producto});

  final ProductoCatalogoEntity producto;

  @override
  Widget build(BuildContext context) {
    final ProductoCatalogoEntity p = producto;
    final int cantidad = context.select((PedidoMaterialCubit c) => c.state.cantidadDe(p.id));
    final String? categoria = p.categoria?.replaceAll('_', ' ');
    return PedidoProductoFila(
      nombre: p.nombre,
      detalle: <String?>[p.nombreComercial, categoria].nonNulls.join(' · ').ifEmptyNull,
      cantidad: cantidad,
      onCantidad: (int n) =>
          context.read<PedidoMaterialCubit>().fijarCantidad(productoId: p.id, nombre: p.nombre, cantidad: n),
    );
  }
}

extension on String {
  String? get ifEmptyNull => isEmpty ? null : this;
}
