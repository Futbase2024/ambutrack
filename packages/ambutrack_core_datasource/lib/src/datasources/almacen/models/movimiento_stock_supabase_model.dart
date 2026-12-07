import 'package:json_annotation/json_annotation.dart';

import '../entities/movimiento_stock_entity.dart';

part 'movimiento_stock_supabase_model.g.dart';

/// Modelo de Supabase para Movimiento de Stock
///
/// DTO que mapea directamente desde/hacia la tabla `movimientos_stock` en PostgreSQL.
@JsonSerializable()
class MovimientoStockSupabaseModel {
  const MovimientoStockSupabaseModel({
    required this.id,
    required this.tipo,
    required this.idProducto,
    required this.cantidad,
    this.idAlmacenOrigen,
    this.idAlmacenDestino,
    this.vehiculoId,
    this.vehiculoDestinoId,
    this.cantidadAnterior,
    this.cantidadNueva,
    this.lote,
    this.numeroSerie,
    this.idServicio,
    this.motivo,
    this.referencia,
    this.usuarioId,
    this.observaciones,
    this.createdAt,
  });

  final String id;

  /// Tipo tal como lo guarda la BD (CHECK: entrada | salida | ajuste | caducidad | transferencia).
  /// Ver [tipoDesdeBd] y [tipoABd].
  final String tipo;

  @JsonKey(name: 'producto_id')
  final String idProducto;

  @JsonKey(name: 'id_almacen_origen')
  final String? idAlmacenOrigen;

  @JsonKey(name: 'id_almacen_destino')
  final String? idAlmacenDestino;

  @JsonKey(name: 'vehiculo_id')
  final String? vehiculoId;

  @JsonKey(name: 'vehiculo_destino_id')
  final String? vehiculoDestinoId;

  final double cantidad;

  @JsonKey(name: 'cantidad_anterior')
  final double? cantidadAnterior;

  @JsonKey(name: 'cantidad_nueva')
  final double? cantidadNueva;

  final String? lote;

  @JsonKey(name: 'numero_serie')
  final String? numeroSerie;

  @JsonKey(name: 'id_servicio')
  final String? idServicio;

  final String? motivo;
  final String? referencia;

  @JsonKey(name: 'usuario_id')
  final String? usuarioId;

  final String? observaciones;

  @JsonKey(name: 'created_at')
  final DateTime? createdAt;

  /// Convierte desde JSON de Supabase
  factory MovimientoStockSupabaseModel.fromJson(Map<String, dynamic> json) =>
      _$MovimientoStockSupabaseModelFromJson(json);

  /// Convierte a JSON para Supabase
  Map<String, dynamic> toJson() => _$MovimientoStockSupabaseModelToJson(this);

  /// Convierte el modelo a entidad de dominio
  MovimientoStockEntity toEntity() {
    return MovimientoStockEntity(
      id: id,
      tipo: tipoDesdeBd(
        tipo,
        idAlmacenOrigen: idAlmacenOrigen,
        idAlmacenDestino: idAlmacenDestino,
        vehiculoDestinoId: vehiculoDestinoId,
      ),
      idProducto: idProducto,
      idAlmacenOrigen: idAlmacenOrigen,
      idAlmacenDestino: idAlmacenDestino,
      vehiculoId: vehiculoId,
      vehiculoDestinoId: vehiculoDestinoId,
      cantidad: cantidad,
      cantidadAnterior: cantidadAnterior,
      cantidadNueva: cantidadNueva,
      lote: lote,
      numeroSerie: numeroSerie,
      idServicio: idServicio,
      motivo: motivo,
      referencia: referencia,
      usuarioId: usuarioId,
      observaciones: observaciones,
      createdAt: createdAt,
    );
  }

  /// Crea el modelo desde una entidad de dominio
  factory MovimientoStockSupabaseModel.fromEntity(MovimientoStockEntity entity) {
    return MovimientoStockSupabaseModel(
      id: entity.id,
      tipo: tipoABd(entity.tipo),
      idProducto: entity.idProducto,
      idAlmacenOrigen: entity.idAlmacenOrigen,
      idAlmacenDestino: entity.idAlmacenDestino,
      vehiculoId: entity.vehiculoId,
      vehiculoDestinoId: entity.vehiculoDestinoId,
      cantidad: entity.cantidad,
      cantidadAnterior: entity.cantidadAnterior,
      cantidadNueva: entity.cantidadNueva,
      lote: entity.lote,
      numeroSerie: entity.numeroSerie,
      idServicio: entity.idServicio,
      motivo: entity.motivo,
      referencia: entity.referencia,
      usuarioId: entity.usuarioId,
      observaciones: entity.observaciones,
      createdAt: entity.createdAt,
    );
  }

  /// Traduce el tipo de la BD al enum de la app.
  ///
  /// La BD solo distingue `entrada | salida | ajuste | caducidad | transferencia`; el sentido de
  /// una transferencia se deduce de los almacenes y del vehículo de destino. Los códigos antiguos
  /// en mayúsculas (`TRANSFERENCIA_A_VEHICULO`…) se siguen aceptando.
  static TipoMovimientoStock tipoDesdeBd(
    String tipo, {
    String? idAlmacenOrigen,
    String? idAlmacenDestino,
    String? vehiculoDestinoId,
  }) {
    switch (tipo.toLowerCase()) {
      case 'transferencia':
        if (vehiculoDestinoId != null && idAlmacenOrigen != null) {
          return TipoMovimientoStock.transferenciaAVehiculo;
        }
        if (idAlmacenDestino != null && idAlmacenOrigen == null) {
          return TipoMovimientoStock.transferenciaDeVehiculo;
        }
        return TipoMovimientoStock.transferenciaEntreVehiculos;
      case 'salida':
        return vehiculoDestinoId != null
            ? TipoMovimientoStock.transferenciaAVehiculo
            : TipoMovimientoStock.consumoServicio;
      case 'entrada':
        return TipoMovimientoStock.entradaCompra;
      case 'caducidad':
        return TipoMovimientoStock.bajaCaducidad;
      case 'ajuste':
        return TipoMovimientoStock.ajusteInventario;
      default:
        return TipoMovimientoStock.fromCode(tipo);
    }
  }

  /// Traduce el enum de la app al valor que admite el CHECK de la BD.
  static String tipoABd(TipoMovimientoStock tipo) {
    switch (tipo) {
      case TipoMovimientoStock.entradaCompra:
        return 'entrada';
      case TipoMovimientoStock.transferenciaAVehiculo:
      case TipoMovimientoStock.transferenciaDeVehiculo:
      case TipoMovimientoStock.transferenciaEntreVehiculos:
        return 'transferencia';
      case TipoMovimientoStock.consumoServicio:
      case TipoMovimientoStock.bajaDeterioro:
      case TipoMovimientoStock.devolucionProveedor:
        return 'salida';
      case TipoMovimientoStock.ajusteInventario:
        return 'ajuste';
      case TipoMovimientoStock.bajaCaducidad:
        return 'caducidad';
    }
  }
}
