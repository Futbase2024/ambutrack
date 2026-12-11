import 'package:equatable/equatable.dart';

import 'pedido_reposicion_entity.dart';

// ------------------------------------------------------------------------------------------- Consumo por servicio

/// Material de la dotación usado en un servicio (`fn_consumir_material_servicio`)
class LineaConsumoServicio extends Equatable {
  const LineaConsumoServicio({required this.stockVehiculoId, required this.cantidad});

  final String stockVehiculoId;
  final int cantidad;

  Map<String, dynamic> toJson() => <String, dynamic>{'stock_vehiculo_id': stockVehiculoId, 'cantidad': cantidad};

  @override
  List<Object?> get props => <Object?>[stockVehiculoId, cantidad];
}

/// Una línea consumida: [sinStock] son las unidades que no constaban en el vehículo
class LineaConsumoResultado extends Equatable {
  const LineaConsumoResultado({required this.producto, required this.cantidad, this.sinStock = 0});

  final String producto;
  final int cantidad;
  final int sinStock;

  @override
  List<Object?> get props => <Object?>[producto, cantidad, sinStock];
}

/// Resultado de registrar el consumo: líneas descontadas y, si se pidió, el pedido de reposición creado
class ResultadoConsumoServicio extends Equatable {
  const ResultadoConsumoServicio({required this.consumos, this.pedido});

  final List<LineaConsumoResultado> consumos;
  final ResultadoPedidoReposicion? pedido;

  @override
  List<Object?> get props => <Object?>[consumos, pedido];
}

/// Material ya consumido en un traslado, agregado por producto (`fn_consumo_material_traslado`)
class ConsumoMaterialEntity extends Equatable {
  const ConsumoMaterialEntity({
    required this.productoId,
    required this.productoNombre,
    required this.cantidad,
    this.ultimo,
  });

  final String productoId;
  final String productoNombre;
  final int cantidad;
  final DateTime? ultimo;

  @override
  List<Object?> get props => <Object?>[productoId, productoNombre, cantidad, ultimo];
}

// ------------------------------------------------------------------------------------------- Recepción de compra

/// Línea de una recepción de compra (`fn_recepcionar_compra`)
class LineaRecepcionCompra extends Equatable {
  const LineaRecepcionCompra({
    required this.productoId,
    required this.cantidad,
    this.lote,
    this.fechaCaducidad,
    this.numeroSerie,
    this.precioUnitario,
  });

  final String productoId;
  final int cantidad;
  final String? lote;
  final DateTime? fechaCaducidad;
  final String? numeroSerie;
  final double? precioUnitario;

  Map<String, dynamic> toJson() {
    final DateTime? cad = fechaCaducidad;
    return <String, dynamic>{
      'producto_id': productoId,
      'cantidad': cantidad,
      'lote': lote,
      'fecha_caducidad': cad == null
          ? null
          : '${cad.year.toString().padLeft(4, '0')}-${cad.month.toString().padLeft(2, '0')}-'
                '${cad.day.toString().padLeft(2, '0')}',
      'numero_serie': numeroSerie,
      'precio_unitario': precioUnitario,
    };
  }

  @override
  List<Object?> get props => <Object?>[productoId, cantidad, lote, fechaCaducidad, numeroSerie, precioUnitario];
}

/// Resultado de una recepción: número de entrada (ENT-AAAA-NNNNN), líneas y unidades
class ResultadoRecepcionCompra extends Equatable {
  const ResultadoRecepcionCompra({
    required this.entradaId,
    required this.numeroEntrada,
    required this.lineas,
    required this.unidades,
  });

  final String entradaId;
  final String numeroEntrada;
  final int lineas;
  final int unidades;

  @override
  List<Object?> get props => <Object?>[entradaId, numeroEntrada, lineas, unidades];
}

// ------------------------------------------------------------------------------------------- Checklist ↔ producto

/// Ítem de la plantilla de checklist con el producto enlazado (si lo tiene)
class ItemChecklistProductoEntity extends Equatable {
  const ItemChecklistProductoEntity({
    required this.id,
    required this.tipoChecklist,
    required this.categoria,
    required this.itemNombre,
    required this.cantidadRequerida,
    this.productoId,
    this.productoNombre,
  });

  final String id;
  final String tipoChecklist;
  final String categoria;
  final String itemNombre;
  final int cantidadRequerida;
  final String? productoId;
  final String? productoNombre;

  bool get enlazado => productoId != null;

  @override
  List<Object?> get props => <Object?>[id, tipoChecklist, categoria, itemNombre, cantidadRequerida, productoId];
}
