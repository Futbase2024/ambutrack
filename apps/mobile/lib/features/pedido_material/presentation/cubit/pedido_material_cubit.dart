import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/error_mapper.dart';
import '../../domain/repositories/pedido_material_repository.dart';
import 'pedido_material_state.dart';

export 'pedido_material_state.dart';

/// Resultado de enviar el pedido: [resultado] si fue bien, [error] si no
typedef EnvioPedido = ({ResultadoPedidoReposicion? resultado, String? error});

/// Pedido de material del vehículo: elegir productos y unidades y enviarlos juntos a farmacia
class PedidoMaterialCubit extends Cubit<PedidoMaterialState> {
  PedidoMaterialCubit(this._repository, {required this.vehiculoId}) : super(const PedidoMaterialState());

  final PedidoMaterialRepository _repository;
  final String vehiculoId;

  /// Máximo de unidades por línea (igual que la RPC)
  static const int maxUnidades = 999;

  Future<void> cargar() async {
    emit(state.copyWith(cargando: true));
    try {
      final List<StockVehiculoEntity> lineas = await _repository.getDotacion(vehiculoId);
      emit(state.copyWith(
        cargando: false,
        matricula: lineas.map((StockVehiculoEntity l) => l.matricula).nonNulls.firstOrNull,
        dotacion: agruparDotacion(lineas),
      ));
    } catch (e) {
      debugPrint('❌ [PedidoMaterialCubit] $e');
      emit(state.copyWith(cargando: false, error: ErrorMapper.mensaje(e, accion: 'cargar el material del vehículo')));
    }
  }

  /// Carga el catálogo la primera vez que se pide
  Future<void> cargarCatalogo() async {
    if (state.catalogo != null || state.cargandoCatalogo) {
      return;
    }
    emit(state.copyWith(cargandoCatalogo: true));
    try {
      final List<ProductoCatalogoEntity> catalogo = await _repository.getCatalogo();
      emit(state.copyWith(cargandoCatalogo: false, catalogo: catalogo));
    } catch (e) {
      debugPrint('❌ [PedidoMaterialCubit] catálogo: $e');
      emit(state.copyWith(
        cargandoCatalogo: false,
        errorCatalogo: ErrorMapper.mensaje(e, accion: 'cargar el catálogo'),
      ));
    }
  }

  void buscar(String texto) => emit(state.copyWith(busqueda: texto.trim()));

  /// Fija las unidades de un producto; 0 lo quita del pedido
  void fijarCantidad({
    required String productoId,
    required String nombre,
    required int cantidad,
    CausaReposicion causa = CausaReposicion.falta,
  }) {
    final Map<String, LineaPedidoReposicion> lineas = Map<String, LineaPedidoReposicion>.of(state.lineas);
    final int c = cantidad.clamp(0, maxUnidades);
    final LineaPedidoReposicion? actual = lineas[productoId];
    if (c == 0) {
      lineas.remove(productoId);
    } else if (actual != null) {
      lineas[productoId] = actual.copyWith(cantidad: c);
    } else {
      lineas[productoId] = LineaPedidoReposicion(
        productoId: productoId,
        productoNombre: nombre.toUpperCase(),
        cantidad: c,
        causa: causa,
      );
    }
    emit(state.copyWith(lineas: lineas));
  }

  void cambiarCausa(String productoId, CausaReposicion causa) {
    final LineaPedidoReposicion? actual = state.lineas[productoId];
    if (actual == null) {
      return;
    }
    emit(state.copyWith(
      lineas: <String, LineaPedidoReposicion>{...state.lineas, productoId: actual.copyWith(causa: causa)},
    ));
  }

  void vaciar() => emit(state.copyWith(lineas: const <String, LineaPedidoReposicion>{}));

  /// Envía el pedido. Si fue bien vacía las líneas
  Future<EnvioPedido> enviar({String? observaciones}) async {
    if (state.lineas.isEmpty || state.enviando) {
      return (resultado: null, error: 'Añade al menos un material al pedido.');
    }
    emit(state.copyWith(enviando: true));
    try {
      final ResultadoPedidoReposicion r = await _repository.enviarPedido(
        vehiculoId: vehiculoId,
        lineas: state.lineas.values.toList(),
        observaciones: observaciones,
      );
      emit(state.copyWith(enviando: false, lineas: const <String, LineaPedidoReposicion>{}));
      return (resultado: r, error: null);
    } catch (e) {
      debugPrint('❌ [PedidoMaterialCubit] enviar: $e');
      emit(state.copyWith(enviando: false));
      return (resultado: null, error: ErrorMapper.mensaje(e, accion: 'enviar el pedido'));
    }
  }
}

/// Suma las líneas de un mismo producto (plantilla + extras) y ordena: faltas y caducados primero
@visibleForTesting
List<ProductoDotacion> agruparDotacion(List<StockVehiculoEntity> lineas) {
  final Map<String, ProductoDotacion> porProducto = <String, ProductoDotacion>{};
  for (final StockVehiculoEntity l in lineas) {
    if (l.excluido || l.esDocumento) {
      continue;
    }
    final ProductoDotacion? previo = porProducto[l.productoId];
    porProducto[l.productoId] = ProductoDotacion(
      productoId: l.productoId,
      nombre: (l.productoNombre ?? 'MATERIAL').toUpperCase(),
      categoria: previo?.categoria ?? l.categoriaNombre,
      actual: (previo?.actual ?? 0) + l.cantidadActual,
      minima: (previo?.minima ?? 0) + (l.cantidadMinima ?? 0),
      caducado: (previo?.caducado ?? false) || l.estadoCaducidad == 'caducado',
    );
  }
  int prioridad(ProductoDotacion p) => (p.faltan > 0 || p.caducado) ? 0 : 1;
  return porProducto.values.toList()
    ..sort((ProductoDotacion a, ProductoDotacion b) {
      final int c = prioridad(a).compareTo(prioridad(b));
      return c != 0 ? c : a.nombre.compareTo(b.nombre);
    });
}
