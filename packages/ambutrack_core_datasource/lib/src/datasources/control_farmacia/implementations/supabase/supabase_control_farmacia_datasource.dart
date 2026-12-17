import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../control_farmacia_contract.dart';
import '../../entities/control_farmacia_entity.dart';
import '../../models/control_farmacia_supabase_model.dart';

/// Implementación Supabase del control de farmacia
class SupabaseControlFarmaciaDataSource implements ControlFarmaciaDataSource {
  SupabaseControlFarmaciaDataSource({SupabaseClient? supabase}) : _supabase = supabase ?? Supabase.instance.client;

  final SupabaseClient _supabase;

  static const String _funcion = 'leer-control-farmacia';

  @override
  Future<List<RevisionFarmaciaEntity>> getRevisiones({int limite = 60}) async {
    try {
      debugPrint('📥 ControlFarmaciaDataSource: revisiones');
      final List<Map<String, dynamic>> filas = await _supabase
          .from('farmacia_revisiones')
          .select(RevisionFarmaciaSupabaseModel.select)
          .order('created_at', ascending: false)
          .limit(limite);
      return filas.map((Map<String, dynamic> j) => RevisionFarmaciaSupabaseModel(j).toEntity()).toList();
    } on PostgrestException catch (e) {
      debugPrint('❌ ControlFarmaciaDataSource.getRevisiones: ${e.message}');
      throw ControlFarmaciaException(e.message);
    }
  }

  @override
  Future<List<RevisionFarmaciaLineaEntity>> getLineas(String revisionId) async {
    try {
      debugPrint('📥 ControlFarmaciaDataSource: líneas de $revisionId');
      final List<Map<String, dynamic>> filas = await _supabase
          .from('farmacia_revision_lineas')
          .select(RevisionFarmaciaLineaSupabaseModel.select)
          .eq('revision_id', revisionId)
          .order('orden');
      return filas.map((Map<String, dynamic> j) => RevisionFarmaciaLineaSupabaseModel(j).toEntity()).toList();
    } on PostgrestException catch (e) {
      debugPrint('❌ ControlFarmaciaDataSource.getLineas: ${e.message}');
      throw ControlFarmaciaException(e.message);
    }
  }

  @override
  Future<List<EstadoControlFarmaciaEntity>> getEstadoActual() async {
    try {
      debugPrint('📥 ControlFarmaciaDataSource: estado actual de la hoja');
      final Object? res = await _supabase.rpc<Object?>('fn_farmacia_estado_control');
      if (res is! List) {
        return const <EstadoControlFarmaciaEntity>[];
      }
      return res
          .whereType<Map<String, dynamic>>()
          .map((Map<String, dynamic> j) => EstadoControlFarmaciaModel(j).toEntity())
          .toList();
    } on PostgrestException catch (e) {
      debugPrint('❌ ControlFarmaciaDataSource.getEstadoActual: ${e.message}');
      throw ControlFarmaciaException(e.message);
    }
  }

  @override
  Future<List<ProductoFarmaciaEntity>> getCatalogo() async {
    try {
      final List<Map<String, dynamic>> filas = await _supabase
          .from('productos')
          .select(ProductoFarmaciaSupabaseModel.select)
          .eq('activo', true)
          .order('nombre');
      return filas.map((Map<String, dynamic> j) => ProductoFarmaciaSupabaseModel(j).toEntity()).toList();
    } on PostgrestException catch (e) {
      debugPrint('❌ ControlFarmaciaDataSource.getCatalogo: ${e.message}');
      throw ControlFarmaciaException(e.message);
    }
  }

  @override
  Future<Map<String, int>> getStockActual() async {
    try {
      final Object? res = await _supabase.rpc<Object?>('fn_farmacia_stock_actual');
      if (res is! List) {
        return const <String, int>{};
      }
      return <String, int>{
        for (final Map<String, dynamic> j in res.whereType<Map<String, dynamic>>())
          j['producto_id'].toString(): (j['cantidad'] as num?)?.toInt() ?? 0,
      };
    } on PostgrestException catch (e) {
      debugPrint('❌ ControlFarmaciaDataSource.getStockActual: ${e.message}');
      throw ControlFarmaciaException(e.message);
    }
  }

  @override
  Future<ProductoFarmaciaEntity> crearProducto({required String nombre, required String categoria}) async {
    try {
      debugPrint('💾 ControlFarmaciaDataSource: alta de producto $nombre ($categoria)');
      final Map<String, dynamic> fila = await _supabase
          .from('productos')
          .insert(<String, dynamic>{
            'nombre': nombre.trim().toUpperCase(),
            'categoria': categoria,
            'tiene_caducidad': true,
            'activo': true,
          })
          .select(ProductoFarmaciaSupabaseModel.select)
          .single();
      return ProductoFarmaciaSupabaseModel(fila).toEntity();
    } on PostgrestException catch (e) {
      debugPrint('❌ ControlFarmaciaDataSource.crearProducto: ${e.message}');
      throw ControlFarmaciaException(e.message);
    }
  }

  @override
  Future<LecturaControlFarmaciaEntity> leerDocumento(DocumentoControlFarmacia documento) async {
    try {
      debugPrint('📄 ControlFarmaciaDataSource: leyendo ${documento.nombre ?? documento.mediaType} con IA');
      final FunctionResponse res = await _supabase.functions.invoke(
        _funcion,
        body: <String, dynamic>{
          'documento': <String, dynamic>{'media_type': documento.mediaType, 'data': base64Encode(documento.bytes)},
        },
      );
      final Object? data = res.data;
      if (data is! Map<String, dynamic>) {
        throw const ControlFarmaciaException('Respuesta inesperada al leer la hoja');
      }
      return LecturaControlFarmaciaModel(data).toEntity();
    } on FunctionException catch (e) {
      final Object? details = e.details;
      final String mensaje = switch (e.status) {
        _ when details is Map && details['error'] is String => details['error'] as String,
        0 || 404 => 'El servicio de lectura con IA no está disponible. '
            'Comprueba la conexión o avisa al administrador (función $_funcion).',
        _ => 'No se pudo leer la hoja (${e.status})',
      };
      debugPrint('❌ ControlFarmaciaDataSource.leerDocumento: $mensaje');
      throw ControlFarmaciaException(mensaje);
    }
  }

  @override
  Future<ResultadoRevisionFarmacia> registrarRevision({
    required List<LineaRevisionFarmaciaInput> lineas,
    required OrigenRevisionFarmacia origen,
    String? documentoNombre,
    String? observaciones,
  }) async {
    try {
      debugPrint('💾 ControlFarmaciaDataSource: revisión ${origen.valor} con ${lineas.length} líneas');
      final Object? res = await _supabase.rpc<Object?>(
        'fn_registrar_revision_farmacia',
        params: <String, dynamic>{
          'p_lineas': lineas.map((LineaRevisionFarmaciaInput l) => LineaRevisionFarmaciaModel(l).toJson()).toList(),
          'p_origen': origen.valor,
          'p_documento': documentoNombre,
          'p_observaciones': observaciones,
        },
      );
      if (res is! Map<String, dynamic>) {
        throw const ControlFarmaciaException('Respuesta inesperada al grabar la revisión');
      }
      return ResultadoRevisionFarmaciaModel(res).toEntity();
    } on PostgrestException catch (e) {
      debugPrint('❌ ControlFarmaciaDataSource.registrarRevision: ${e.message}');
      throw ControlFarmaciaException(e.message);
    }
  }

  @override
  Future<void> quitarDeControl(String productoId) async {
    try {
      await _supabase
          .rpc<void>('fn_farmacia_quitar_de_control', params: <String, dynamic>{'p_producto_id': productoId});
    } on PostgrestException catch (e) {
      debugPrint('❌ ControlFarmaciaDataSource.quitarDeControl: ${e.message}');
      throw ControlFarmaciaException(e.message);
    }
  }
}
