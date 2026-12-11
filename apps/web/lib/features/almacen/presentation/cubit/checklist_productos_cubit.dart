import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/almacen/domain/repositories/reposicion_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ChecklistProductosState extends Equatable {
  const ChecklistProductosState({
    this.cargando = true,
    this.items = const <ItemChecklistProductoEntity>[],
    this.productos = const <ProductoCatalogoEntity>[],
    this.tipo,
    this.soloSinEnlazar = true,
    this.query = '',
    this.guardandoId,
    this.error,
  });

  final bool cargando;
  final List<ItemChecklistProductoEntity> items;
  final List<ProductoCatalogoEntity> productos;

  /// Tipo de checklist filtrado (null = todos)
  final String? tipo;
  final bool soloSinEnlazar;
  final String query;

  /// Ítem que se está guardando
  final String? guardandoId;
  final String? error;

  List<String> get tipos => items.map((ItemChecklistProductoEntity i) => i.tipoChecklist).toSet().toList()..sort();

  int get enlazados => items.where((ItemChecklistProductoEntity i) => i.enlazado).length;

  List<ItemChecklistProductoEntity> get visibles {
    final String q = query.trim().toUpperCase();
    return items.where((ItemChecklistProductoEntity i) {
      return (tipo == null || i.tipoChecklist == tipo) &&
          (!soloSinEnlazar || !i.enlazado) &&
          (q.isEmpty || i.itemNombre.toUpperCase().contains(q) || i.categoria.toUpperCase().contains(q));
    }).toList();
  }

  ChecklistProductosState copyWith({
    bool? cargando,
    List<ItemChecklistProductoEntity>? items,
    List<ProductoCatalogoEntity>? productos,
    String? Function()? tipo,
    bool? soloSinEnlazar,
    String? query,
    String? Function()? guardandoId,
    String? error,
  }) {
    return ChecklistProductosState(
      cargando: cargando ?? this.cargando,
      items: items ?? this.items,
      productos: productos ?? this.productos,
      tipo: tipo == null ? this.tipo : tipo(),
      soloSinEnlazar: soloSinEnlazar ?? this.soloSinEnlazar,
      query: query ?? this.query,
      guardandoId: guardandoId == null ? this.guardandoId : guardandoId(),
      error: error,
    );
  }

  @override
  List<Object?> get props => <Object?>[cargando, items, productos, tipo, soloSinEnlazar, query, guardandoId, error];
}

/// Enlace de los ítems del checklist de vehículo con productos del catálogo: un ítem ausente pide reposición sola
class ChecklistProductosCubit extends Cubit<ChecklistProductosState> {
  ChecklistProductosCubit(this._repository) : super(const ChecklistProductosState());

  final ReposicionRepository _repository;

  Future<void> cargar() async {
    emit(state.copyWith(cargando: true));
    try {
      final List<Object> r = await Future.wait<Object>(<Future<Object>>[
        _repository.getItemsChecklistProducto(),
        _repository.getCatalogoProductos(),
      ]);
      emit(state.copyWith(
        cargando: false,
        items: r[0] as List<ItemChecklistProductoEntity>,
        productos: r[1] as List<ProductoCatalogoEntity>,
      ));
    } catch (e) {
      debugPrint('❌ ChecklistProductosCubit: $e');
      emit(state.copyWith(cargando: false, error: e.toString()));
    }
  }

  void filtrarTipo(String? tipo) => emit(state.copyWith(tipo: () => tipo));

  void alternarSoloSinEnlazar() => emit(state.copyWith(soloSinEnlazar: !state.soloSinEnlazar));

  void buscar(String q) => emit(state.copyWith(query: q));

  /// Enlaza el ítem con el producto (null desenlaza); devuelve el error o null
  Future<String?> enlazar(ItemChecklistProductoEntity item, ProductoCatalogoEntity? producto) async {
    emit(state.copyWith(guardandoId: () => item.id));
    try {
      await _repository.enlazarItemChecklist(itemId: item.id, productoId: producto?.id);
      final List<ItemChecklistProductoEntity> items = state.items.map((ItemChecklistProductoEntity i) {
        if (i.id != item.id) {
          return i;
        }
        return ItemChecklistProductoEntity(
          id: i.id,
          tipoChecklist: i.tipoChecklist,
          categoria: i.categoria,
          itemNombre: i.itemNombre,
          cantidadRequerida: i.cantidadRequerida,
          productoId: producto?.id,
          productoNombre: producto?.nombre.toUpperCase(),
        );
      }).toList();
      emit(state.copyWith(items: items, guardandoId: () => null));
      return null;
    } catch (e) {
      debugPrint('❌ ChecklistProductosCubit.enlazar: $e');
      emit(state.copyWith(guardandoId: () => null));
      return e.toString();
    }
  }
}
