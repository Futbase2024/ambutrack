import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/almacen/domain/repositories/almacen_repository.dart';
import 'package:ambutrack_web/features/almacen/domain/repositories/producto_repository.dart';
import 'package:ambutrack_web/features/almacen/domain/repositories/reposicion_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Línea añadida a la recepción, con el producto para mostrarla y validar
class LineaRecepcionBorrador extends Equatable {
  const LineaRecepcionBorrador({required this.producto, required this.linea});

  final ProductoEntity producto;
  final LineaRecepcionCompra linea;

  @override
  List<Object?> get props => <Object?>[producto.id, linea];
}

class RecepcionCompraState extends Equatable {
  const RecepcionCompraState({
    this.cargando = true,
    this.guardando = false,
    this.proveedores = const <ProveedorEntity>[],
    this.productos = const <ProductoEntity>[],
    this.lineas = const <LineaRecepcionBorrador>[],
    this.error,
  });

  final bool cargando;
  final bool guardando;
  final List<ProveedorEntity> proveedores;
  final List<ProductoEntity> productos;
  final List<LineaRecepcionBorrador> lineas;

  /// Error al cargar proveedores o productos
  final String? error;

  int get unidades => lineas.fold<int>(0, (int t, LineaRecepcionBorrador l) => t + l.linea.cantidad);

  RecepcionCompraState copyWith({
    bool? cargando,
    bool? guardando,
    List<ProveedorEntity>? proveedores,
    List<ProductoEntity>? productos,
    List<LineaRecepcionBorrador>? lineas,
    String? error,
  }) {
    return RecepcionCompraState(
      cargando: cargando ?? this.cargando,
      guardando: guardando ?? this.guardando,
      proveedores: proveedores ?? this.proveedores,
      productos: productos ?? this.productos,
      lineas: lineas ?? this.lineas,
      error: error,
    );
  }

  @override
  List<Object?> get props => <Object?>[cargando, guardando, proveedores, productos, lineas, error];
}

/// Resultado de guardar: la recepción hecha o el error
typedef GuardadoRecepcion = ({ResultadoRecepcionCompra? resultado, String? error});

/// Recepción de una compra con varias líneas (`fn_recepcionar_compra`)
class RecepcionCompraCubit extends Cubit<RecepcionCompraState> {
  RecepcionCompraCubit(this._reposicion, this._almacen, this._productos) : super(const RecepcionCompraState());

  final ReposicionRepository _reposicion;
  final AlmacenRepository _almacen;
  final ProductoRepository _productos;

  Future<void> cargar() async {
    emit(state.copyWith(cargando: true));
    try {
      final List<Object> r = await Future.wait<Object>(<Future<Object>>[
        _almacen.getAllProveedores(),
        _productos.getAll(),
      ]);
      final List<ProductoEntity> productos = (r[1] as List<ProductoEntity>)
          .where((ProductoEntity p) => p.activo)
          .toList()
        ..sort((ProductoEntity a, ProductoEntity b) => a.nombre.toUpperCase().compareTo(b.nombre.toUpperCase()));
      emit(state.copyWith(cargando: false, proveedores: r[0] as List<ProveedorEntity>, productos: productos));
    } catch (e) {
      debugPrint('❌ RecepcionCompraCubit: $e');
      emit(state.copyWith(cargando: false, error: e.toString()));
    }
  }

  /// Valida y añade la línea; devuelve el error o null
  String? anadir(ProductoEntity producto, LineaRecepcionCompra linea) {
    final String? error = validarLineaRecepcion(producto, linea);
    if (error != null) {
      return error;
    }
    final String? serie = linea.numeroSerie;
    if (serie != null &&
        state.lineas.any((LineaRecepcionBorrador l) => l.producto.id == producto.id && l.linea.numeroSerie == serie)) {
      return 'El número de serie $serie ya está en la recepción.';
    }
    emit(state.copyWith(lineas: <LineaRecepcionBorrador>[
      ...state.lineas,
      LineaRecepcionBorrador(producto: producto, linea: linea),
    ]));
    return null;
  }

  void quitar(int indice) {
    final List<LineaRecepcionBorrador> lineas = List<LineaRecepcionBorrador>.of(state.lineas)..removeAt(indice);
    emit(state.copyWith(lineas: lineas));
  }

  Future<GuardadoRecepcion> guardar({
    String? proveedorId,
    String? numeroFactura,
    DateTime? fechaFactura,
    String? observaciones,
  }) async {
    if (state.lineas.isEmpty) {
      return (resultado: null, error: 'Añade al menos una línea.');
    }
    emit(state.copyWith(guardando: true));
    try {
      final ResultadoRecepcionCompra r = await _reposicion.recepcionarCompra(
        proveedorId: proveedorId,
        numeroFactura: numeroFactura,
        fechaFactura: fechaFactura,
        observaciones: observaciones,
        lineas: state.lineas.map((LineaRecepcionBorrador l) => l.linea).toList(),
      );
      emit(state.copyWith(guardando: false, lineas: const <LineaRecepcionBorrador>[]));
      return (resultado: r, error: null);
    } catch (e) {
      debugPrint('❌ RecepcionCompraCubit.guardar: $e');
      emit(state.copyWith(guardando: false));
      return (resultado: null, error: e.toString());
    }
  }
}

/// Reglas del producto (mismas que `fn_recepcionar_compra`); devuelve el error o null
String? validarLineaRecepcion(ProductoEntity producto, LineaRecepcionCompra linea) {
  final String nombre = producto.nombre.toUpperCase();
  if (linea.cantidad <= 0) {
    return 'La cantidad debe ser mayor que cero.';
  }
  if (producto.loteObligatorio && (linea.lote ?? '').isEmpty) {
    return '$nombre exige lote.';
  }
  if (producto.tieneCaducidad && linea.fechaCaducidad == null) {
    return '$nombre tiene caducidad: indica la fecha.';
  }
  if (producto.numeroSerieObligatorio) {
    if ((linea.numeroSerie ?? '').isEmpty) {
      return '$nombre exige número de serie.';
    }
    if (linea.cantidad != 1) {
      return 'Con número de serie cada línea es una unidad.';
    }
  }
  final double? precio = linea.precioUnitario;
  if (precio != null && precio < 0) {
    return 'El precio no puede ser negativo.';
  }
  return null;
}
