import 'package:ambutrack_core_datasource/src/datasources/almacen/entities/movimiento_stock_entity.dart';
import 'package:ambutrack_core_datasource/src/datasources/almacen/models/movimiento_stock_supabase_model.dart';
import 'package:flutter_test/flutter_test.dart';

/// Fila tal como la devuelve `movimientos_stock`
Map<String, dynamic> _fila(String tipo, {String? almOrigen, String? almDestino, String? vehDestino}) {
  return <String, dynamic>{
    'id': 'mov-1',
    'tipo': tipo,
    'producto_id': 'prod-1',
    'cantidad': 3,
    'cantidad_anterior': 2,
    'cantidad_nueva': 5,
    'id_almacen_origen': almOrigen,
    'id_almacen_destino': almDestino,
    'vehiculo_id': vehDestino,
    'vehiculo_destino_id': vehDestino,
    'lote': 'L-1',
    'created_at': '2026-12-04T10:00:00+00:00',
  };
}

TipoMovimientoStock _tipo(Map<String, dynamic> json) => MovimientoStockSupabaseModel.fromJson(json).toEntity().tipo;

void main() {
  group('MovimientoStockSupabaseModel · lectura', () {
    test('lee producto_id, vehículo y cantidades de la fila', () {
      final MovimientoStockEntity m =
          MovimientoStockSupabaseModel.fromJson(_fila('transferencia', almOrigen: 'alm-1', vehDestino: 'veh-1'))
              .toEntity();

      expect(m.idProducto, 'prod-1');
      expect(m.vehiculoId, 'veh-1');
      expect(m.vehiculoDestinoId, 'veh-1');
      expect(m.cantidad, 3);
      expect(m.cantidadNueva, 5);
      expect(m.lote, 'L-1');
    });

    test('transferencia del almacén a un vehículo', () {
      expect(_tipo(_fila('transferencia', almOrigen: 'alm-1', vehDestino: 'veh-1')),
          TipoMovimientoStock.transferenciaAVehiculo);
    });

    test('transferencia de un vehículo al almacén (devolución)', () {
      expect(_tipo(_fila('transferencia', almDestino: 'alm-1')), TipoMovimientoStock.transferenciaDeVehiculo);
    });

    test('transferencia sin almacén origen ni destino: entre vehículos', () {
      expect(_tipo(_fila('transferencia', vehDestino: 'veh-2')), TipoMovimientoStock.transferenciaEntreVehiculos);
    });

    test('salida histórica con vehículo destino se lee como traspaso', () {
      expect(_tipo(_fila('salida', almOrigen: 'alm-1', vehDestino: 'veh-1')),
          TipoMovimientoStock.transferenciaAVehiculo);
    });

    test('salida sin vehículo destino es consumo', () {
      expect(_tipo(_fila('salida')), TipoMovimientoStock.consumoServicio);
    });

    test('entrada, caducidad y ajuste', () {
      expect(_tipo(_fila('entrada')), TipoMovimientoStock.entradaCompra);
      expect(_tipo(_fila('caducidad')), TipoMovimientoStock.bajaCaducidad);
      expect(_tipo(_fila('ajuste')), TipoMovimientoStock.ajusteInventario);
    });

    test('sigue aceptando los códigos antiguos en mayúsculas', () {
      expect(_tipo(_fila('BAJA_DETERIORO')), TipoMovimientoStock.bajaDeterioro);
    });
  });

  group('MovimientoStockSupabaseModel · escritura', () {
    test('todos los tipos se escriben con un valor válido para el CHECK de la BD', () {
      const Set<String> validos = <String>{'entrada', 'salida', 'ajuste', 'caducidad', 'transferencia'};
      for (final TipoMovimientoStock t in TipoMovimientoStock.values) {
        expect(validos, contains(MovimientoStockSupabaseModel.tipoABd(t)), reason: t.name);
      }
    });

    test('toJson usa producto_id y el tipo de la BD', () {
      const MovimientoStockEntity m = MovimientoStockEntity(
        id: 'mov-2',
        tipo: TipoMovimientoStock.transferenciaAVehiculo,
        idProducto: 'prod-9',
        cantidad: 1,
        vehiculoDestinoId: 'veh-9',
      );
      final Map<String, dynamic> json = MovimientoStockSupabaseModel.fromEntity(m).toJson();

      expect(json['producto_id'], 'prod-9');
      expect(json['tipo'], 'transferencia');
      expect(json['vehiculo_destino_id'], 'veh-9');
      expect(json.containsKey('id_producto'), isFalse);
    });
  });
}
