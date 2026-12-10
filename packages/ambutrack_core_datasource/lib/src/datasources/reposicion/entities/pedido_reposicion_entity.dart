import 'package:equatable/equatable.dart';

import 'solicitud_reposicion_entity.dart';

/// Producto activo del catálogo que se puede pedir para un vehículo
class ProductoCatalogoEntity extends Equatable {
  const ProductoCatalogoEntity({
    required this.id,
    required this.nombre,
    this.nombreComercial,
    this.categoria,
    this.unidadMedida,
  });

  final String id;
  final String nombre;
  final String? nombreComercial;

  /// Código de categoría (p. ej. `GASES_MEDICINALES`, `FUNGIBLES`)
  final String? categoria;
  final String? unidadMedida;

  @override
  List<Object?> get props => <Object?>[id, nombre, categoria];
}

/// Línea de un pedido de material: producto, unidades y causa
class LineaPedidoReposicion extends Equatable {
  const LineaPedidoReposicion({
    required this.productoId,
    required this.productoNombre,
    required this.cantidad,
    this.causa = CausaReposicion.falta,
  });

  final String productoId;
  final String productoNombre;
  final int cantidad;
  final CausaReposicion causa;

  LineaPedidoReposicion copyWith({int? cantidad, CausaReposicion? causa}) => LineaPedidoReposicion(
    productoId: productoId,
    productoNombre: productoNombre,
    cantidad: cantidad ?? this.cantidad,
    causa: causa ?? this.causa,
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'producto_id': productoId,
    'cantidad': cantidad,
    'causa': causa.valor,
  };

  @override
  List<Object?> get props => <Object?>[productoId, cantidad, causa];
}

/// Solicitud creada (o línea omitida) al enviar un pedido o lecturas de oxígeno
class LineaResultadoReposicion extends Equatable {
  const LineaResultadoReposicion({required this.producto, this.cantidad, this.solicitudId, this.motivo});

  final String producto;
  final int? cantidad;

  /// Id de la solicitud creada (null si se omitió)
  final String? solicitudId;

  /// Motivo de la omisión (p. ej. ya hay una solicitud pendiente)
  final String? motivo;

  @override
  List<Object?> get props => <Object?>[producto, cantidad, solicitudId, motivo];
}

/// Resultado de un pedido de material: solicitudes creadas y líneas omitidas
class ResultadoPedidoReposicion extends Equatable {
  const ResultadoPedidoReposicion({
    this.pedidoId,
    this.creadas = const <LineaResultadoReposicion>[],
    this.omitidas = const <LineaResultadoReposicion>[],
  });

  final String? pedidoId;
  final List<LineaResultadoReposicion> creadas;
  final List<LineaResultadoReposicion> omitidas;

  @override
  List<Object?> get props => <Object?>[pedidoId, creadas, omitidas];
}
