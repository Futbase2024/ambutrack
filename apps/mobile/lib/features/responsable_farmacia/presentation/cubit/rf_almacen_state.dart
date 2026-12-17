import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../utils/rf_linea_stock.dart';

/// Filtros por categoría del almacén
enum RfFiltroAlmacen {
  todos('Todos', null),
  medicacion('Medicación', CategoriaProducto.medicacion),
  fungible('Fungible', CategoriaProducto.fungibles),
  oxigeno('Oxígeno', CategoriaProducto.gasesMedicinales);

  const RfFiltroAlmacen(this.etiqueta, this.categoria);

  final String etiqueta;
  final CategoriaProducto? categoria;
}

class RfAlmacenState extends Equatable {
  const RfAlmacenState({
    this.carga = CargaJefatura.cargando,
    this.lineas = const <RfLineaStock>[],
    this.productos = const <ProductoEntity>[],
    this.vehiculos = const <VehiculoEntity>[],
    this.movimientos = const <MovimientoAlmacenEntity>[],
    this.filtro = RfFiltroAlmacen.todos,
    this.busqueda = '',
    this.procesando = false,
    this.error,
  });

  final CargaJefatura carga;
  final List<RfLineaStock> lineas;

  /// Catálogo activo (para registrar entradas)
  final List<ProductoEntity> productos;

  /// Destinos posibles de una transferencia (vehículos no dados de baja)
  final List<VehiculoEntity> vehiculos;

  /// Últimos movimientos del almacén
  final List<MovimientoAlmacenEntity> movimientos;
  final RfFiltroAlmacen filtro;
  final String busqueda;

  /// Transfiriendo, registrando una entrada o dando de baja
  final bool procesando;
  final String? error;

  /// true si [linea] es (o caduca el mismo día que) el lote que antes caduca de su producto en su almacén.
  /// Si no lo es, transferirlo exige motivo (FEFO).
  bool esFefo(RfLineaStock linea) {
    final List<DateTime> fechas = lineas
        .map((RfLineaStock l) => l.stock)
        .where(
          (StockEntity s) =>
              s.idProducto == linea.stock.idProducto &&
              s.idAlmacen == linea.stock.idAlmacen &&
              !s.caducado &&
              s.cantidadDisponible > 0,
        )
        .map((StockEntity s) => s.fechaCaducidad)
        .whereType<DateTime>()
        .toList()
      ..sort();
    final DateTime? propia = linea.stock.fechaCaducidad;
    if (fechas.isEmpty) {
      return true;
    }
    return propia != null && !propia.isAfter(fechas.first);
  }

  /// Lotes con unidades, filtrados por categoría y búsqueda (producto, lote o código nacional)
  List<RfLineaStock> get visibles {
    final String q = busqueda.trim().toLowerCase();
    final CategoriaProducto? c = filtro.categoria;
    return lineas.where((RfLineaStock l) {
      if (l.stock.cantidadActual <= 0 || (c != null && l.categoria != c)) {
        return false;
      }
      return q.isEmpty ||
          l.producto.toLowerCase().contains(q) ||
          (l.stock.lote ?? '').toLowerCase().contains(q) ||
          CodigoNacional.coincide(CodigoNacional.normalizar(l.codigoNacional), q);
    }).toList();
  }

  RfAlmacenState copyWith({
    CargaJefatura? carga,
    List<RfLineaStock>? lineas,
    List<ProductoEntity>? productos,
    List<VehiculoEntity>? vehiculos,
    List<MovimientoAlmacenEntity>? movimientos,
    RfFiltroAlmacen? filtro,
    String? busqueda,
    bool? procesando,
    String? error,
  }) {
    return RfAlmacenState(
      carga: carga ?? this.carga,
      lineas: lineas ?? this.lineas,
      productos: productos ?? this.productos,
      vehiculos: vehiculos ?? this.vehiculos,
      movimientos: movimientos ?? this.movimientos,
      filtro: filtro ?? this.filtro,
      busqueda: busqueda ?? this.busqueda,
      procesando: procesando ?? this.procesando,
      error: error,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    carga,
    lineas,
    productos,
    vehiculos,
    movimientos,
    filtro,
    busqueda,
    procesando,
    error,
  ];
}
