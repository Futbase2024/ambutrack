import 'package:json_annotation/json_annotation.dart';

import '../entities/movimiento_stock_entity.dart';

part 'movimiento_stock_supabase_model.g.dart';

/// Modelo Supabase para movimientos de stock
@JsonSerializable(explicitToJson: true)
class MovimientoStockSupabaseModel {
  final String id;
  @JsonKey(name: 'stock_vehiculo_id')
  final String? stockVehiculoId;
  @JsonKey(name: 'vehiculo_id')
  final String vehiculoId;
  @JsonKey(name: 'producto_id')
  final String productoId;
  @JsonKey(name: 'tipo_movimiento')
  final String tipoMovimiento;
  final int cantidad;
  @JsonKey(name: 'cantidad_anterior')
  final int? cantidadAnterior;
  @JsonKey(name: 'cantidad_nueva')
  final int? cantidadNueva;
  final String? motivo;
  final String? referencia;
  @JsonKey(name: 'vehiculo_destino_id')
  final String? vehiculoDestinoId;
  @JsonKey(name: 'usuario_id')
  final String? usuarioId;
  @JsonKey(name: 'created_at')
  final DateTime createdAt;
  @JsonKey(name: 'producto_nombre')
  final String? productoNombre;
  @JsonKey(name: 'vehiculo_matricula')
  final String? vehiculoMatricula;

  const MovimientoStockSupabaseModel({
    required this.id,
    this.stockVehiculoId,
    required this.vehiculoId,
    required this.productoId,
    required this.tipoMovimiento,
    required this.cantidad,
    this.cantidadAnterior,
    this.cantidadNueva,
    this.motivo,
    this.referencia,
    this.vehiculoDestinoId,
    this.usuarioId,
    required this.createdAt,
    this.productoNombre,
    this.vehiculoMatricula,
  });

  factory MovimientoStockSupabaseModel.fromJson(Map<String, dynamic> json) =>
      _$MovimientoStockSupabaseModelFromJson(json);

  /// Columnas para leer `movimientos_stock` con producto y vehículo.
  ///
  /// La tabla tiene dos FK a `tvehiculos` (`vehiculo_id` y `vehiculo_destino_id`):
  /// sin indicar la FK, PostgREST rechaza el embebido por ambiguo.
  static const String selectConRelaciones =
      '*, productos(nombre), vehiculo:tvehiculos!movimientos_stock_vehiculo_id_fkey(matricula)';

  /// Adapta una fila real de `movimientos_stock` (columna `tipo`, embebidos
  /// `productos` y `vehiculo`) a las claves que espera [fromJson].
  factory MovimientoStockSupabaseModel.fromFila(Map<String, dynamic> fila) {
    final Object? producto = fila['productos'];
    final Object? vehiculo = fila['vehiculo'];
    return MovimientoStockSupabaseModel.fromJson(<String, dynamic>{
      ...fila,
      'tipo_movimiento': fila['tipo'] ?? fila['tipo_movimiento'],
      'producto_nombre': producto is Map<String, dynamic> ? producto['nombre'] : fila['producto_nombre'],
      'vehiculo_matricula': vehiculo is Map<String, dynamic> ? vehiculo['matricula'] : fila['vehiculo_matricula'],
    });
  }

  Map<String, dynamic> toJson() => _$MovimientoStockSupabaseModelToJson(this);

  MovimientoStockEntity toEntity() {
    return MovimientoStockEntity(
      id: id,
      stockVehiculoId: stockVehiculoId,
      vehiculoId: vehiculoId,
      productoId: productoId,
      tipoMovimiento: TipoMovimientoExtension.fromJson(tipoMovimiento),
      cantidad: cantidad,
      cantidadAnterior: cantidadAnterior,
      cantidadNueva: cantidadNueva,
      motivo: motivo,
      referencia: referencia,
      vehiculoDestinoId: vehiculoDestinoId,
      usuarioId: usuarioId,
      createdAt: createdAt,
      productoNombre: productoNombre,
      vehiculoMatricula: vehiculoMatricula,
    );
  }

  factory MovimientoStockSupabaseModel.fromEntity(
    MovimientoStockEntity entity,
  ) {
    return MovimientoStockSupabaseModel(
      id: entity.id,
      stockVehiculoId: entity.stockVehiculoId,
      vehiculoId: entity.vehiculoId,
      productoId: entity.productoId,
      tipoMovimiento: entity.tipoMovimiento.toJson(),
      cantidad: entity.cantidad,
      cantidadAnterior: entity.cantidadAnterior,
      cantidadNueva: entity.cantidadNueva,
      motivo: entity.motivo,
      referencia: entity.referencia,
      vehiculoDestinoId: entity.vehiculoDestinoId,
      usuarioId: entity.usuarioId,
      createdAt: entity.createdAt,
      productoNombre: entity.productoNombre,
      vehiculoMatricula: entity.vehiculoMatricula,
    );
  }
}
