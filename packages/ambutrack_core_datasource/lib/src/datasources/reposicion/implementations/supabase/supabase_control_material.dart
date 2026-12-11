import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../entities/control_material_entity.dart';
import '../../models/reposicion_supabase_models.dart';
import '../../reposicion_contract.dart';

String? _texto(Object? v) {
  final String? s = v?.toString().trim();
  return (s == null || s.isEmpty) ? null : s;
}

int _entero(Object? v) => v is num ? v.toInt() : (num.tryParse(v?.toString() ?? '')?.toInt() ?? 0);

/// Consumo por servicio, recepción de compras y enlace checklist ↔ producto (Fase 4 de material)
mixin SupabaseControlMaterial {
  SupabaseClient get clienteMaterial;

  Future<dynamic> _rpcMaterial(String fn, Map<String, dynamic> params) async {
    try {
      debugPrint('📦 ReposicionDataSource: $fn');
      return await clienteMaterial.rpc<dynamic>(fn, params: params);
    } on PostgrestException catch (e) {
      debugPrint('❌ ReposicionDataSource.$fn: ${e.message}');
      throw ReposicionException(e.message);
    }
  }

  static String? _limpio(String? s) => (s == null || s.trim().isEmpty) ? null : s.trim();

  Future<ResultadoConsumoServicio> consumirMaterialServicio({
    required String trasladoId,
    required List<LineaConsumoServicio> lineas,
    bool pedirReposicion = true,
    String? observaciones,
  }) async {
    final dynamic r = await _rpcMaterial('fn_consumir_material_servicio', <String, dynamic>{
      'p_traslado_id': trasladoId,
      'p_lineas': lineas.map((LineaConsumoServicio l) => l.toJson()).toList(),
      'p_pedir_reposicion': pedirReposicion,
      'p_observaciones': _limpio(observaciones),
    });
    final Map<String, dynamic> json = r is Map<String, dynamic> ? r : const <String, dynamic>{};
    final Object? pedido = json['pedido'];
    final Object? consumos = json['consumos'];
    return ResultadoConsumoServicio(
      consumos: consumos is List
          ? consumos
                .whereType<Map<String, dynamic>>()
                .map(
                  (Map<String, dynamic> j) => LineaConsumoResultado(
                    producto: _texto(j['producto']) ?? 'MATERIAL',
                    cantidad: _entero(j['cantidad']),
                    sinStock: _entero(j['sin_stock']),
                  ),
                )
                .toList()
          : const <LineaConsumoResultado>[],
      pedido: pedido is Map<String, dynamic> ? ResultadoPedidoSupabaseModel(pedido).toEntity() : null,
    );
  }

  Future<List<ConsumoMaterialEntity>> getConsumoTraslado(String trasladoId) async {
    final dynamic r = await _rpcMaterial('fn_consumo_material_traslado', <String, dynamic>{
      'p_traslado_id': trasladoId,
    });
    if (r is! List) {
      return const <ConsumoMaterialEntity>[];
    }
    return r
        .whereType<Map<String, dynamic>>()
        .map(
          (Map<String, dynamic> j) => ConsumoMaterialEntity(
            productoId: _texto(j['producto_id']) ?? '',
            productoNombre: _texto(j['producto_nombre']) ?? 'MATERIAL',
            cantidad: _entero(j['cantidad']),
            ultimo: DateTime.tryParse(j['ultimo']?.toString() ?? '')?.toLocal(),
          ),
        )
        .toList();
  }

  Future<ResultadoRecepcionCompra> recepcionarCompra({
    String? proveedorId,
    String? numeroFactura,
    DateTime? fechaFactura,
    required List<LineaRecepcionCompra> lineas,
    String? observaciones,
  }) async {
    final DateTime? f = fechaFactura;
    final dynamic r = await _rpcMaterial('fn_recepcionar_compra', <String, dynamic>{
      'p_proveedor_id': proveedorId,
      'p_numero_factura': _limpio(numeroFactura),
      'p_fecha_factura': f == null
          ? null
          : '${f.year.toString().padLeft(4, '0')}-${f.month.toString().padLeft(2, '0')}-'
                '${f.day.toString().padLeft(2, '0')}',
      'p_lineas': lineas.map((LineaRecepcionCompra l) => l.toJson()).toList(),
      'p_observaciones': _limpio(observaciones),
    });
    final Map<String, dynamic> json = r is Map<String, dynamic> ? r : const <String, dynamic>{};
    return ResultadoRecepcionCompra(
      entradaId: _texto(json['entrada_id']) ?? '',
      numeroEntrada: _texto(json['numero_entrada']) ?? '',
      lineas: _entero(json['lineas']),
      unidades: _entero(json['unidades']),
    );
  }

  Future<List<ItemChecklistProductoEntity>> getItemsChecklistProducto() async {
    final List<Map<String, dynamic>> filas = await clienteMaterial
        .from('plantilla_checklist_vehiculo')
        .select('id, tipo_checklist, categoria, item_nombre, cantidad_requerida, producto_id, productos(nombre)')
        .eq('activo', true)
        .order('tipo_checklist')
        .order('categoria')
        .order('orden');
    return filas.map((Map<String, dynamic> j) {
      final Object? p = j['productos'];
      return ItemChecklistProductoEntity(
        id: j['id'].toString(),
        tipoChecklist: _texto(j['tipo_checklist']) ?? '',
        categoria: _texto(j['categoria']) ?? '',
        itemNombre: _texto(j['item_nombre']) ?? '',
        cantidadRequerida: _entero(j['cantidad_requerida']),
        productoId: _texto(j['producto_id']),
        productoNombre: p is Map<String, dynamic> ? _texto(p['nombre'])?.toUpperCase() : null,
      );
    }).toList();
  }

  Future<void> enlazarItemChecklist({required String itemId, String? productoId}) async {
    await _rpcMaterial('fn_enlazar_item_checklist', <String, dynamic>{
      'p_item_id': itemId,
      'p_producto_id': productoId,
    });
  }
}
