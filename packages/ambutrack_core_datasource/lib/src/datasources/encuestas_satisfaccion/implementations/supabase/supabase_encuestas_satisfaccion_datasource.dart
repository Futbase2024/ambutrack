import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../encuestas_satisfaccion_contract.dart';
import '../../entities/encuesta_satisfaccion_entity.dart';
import '../../entities/informe_satisfaccion_entity.dart';
import '../../models/encuesta_satisfaccion_supabase_models.dart';

/// Implementación Supabase: lectura de `encuestas_satisfaccion`, registro e informe por RPC
class SupabaseEncuestasSatisfaccionDataSource implements EncuestasSatisfaccionDataSource {
  SupabaseEncuestasSatisfaccionDataSource({SupabaseClient? supabase})
    : _supabase = supabase ?? Supabase.instance.client;

  final SupabaseClient _supabase;

  static String _dia(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<dynamic> _rpc(String fn, Map<String, dynamic> params) async {
    try {
      debugPrint('📋 EncuestasSatisfaccionDataSource: $fn');
      return await _supabase.rpc<dynamic>(fn, params: params);
    } on PostgrestException catch (e) {
      debugPrint('❌ EncuestasSatisfaccionDataSource.$fn: ${e.message}');
      throw EncuestaSatisfaccionException(e.message);
    }
  }

  @override
  Future<EncuestaSatisfaccionEntity?> getByTraslado(String trasladoId) async {
    try {
      final Map<String, dynamic>? fila = await _supabase
          .from('encuestas_satisfaccion')
          .select(EncuestaSatisfaccionSupabaseModel.select)
          .eq('traslado_id', trasladoId)
          .maybeSingle();
      return fila == null ? null : EncuestaSatisfaccionSupabaseModel.fromJson(fila).toEntity();
    } on PostgrestException catch (e) {
      debugPrint('❌ EncuestasSatisfaccionDataSource.getByTraslado: ${e.message}');
      throw EncuestaSatisfaccionException(e.message);
    }
  }

  @override
  Future<EncuestaSatisfaccionEntity> registrar(NuevaEncuestaSatisfaccion encuesta) async {
    final dynamic res = await _rpc('fn_registrar_encuesta_satisfaccion', encuesta.toRpcParams());
    if (res is! Map<String, dynamic>) {
      throw const EncuestaSatisfaccionException('Respuesta inesperada al registrar la encuesta');
    }
    return EncuestaSatisfaccionSupabaseModel.fromJson(res).toEntity();
  }

  @override
  Future<InformeSatisfaccionEntity> getInforme({required DateTime desde, required DateTime hasta}) async {
    final dynamic res = await _rpc('fn_informe_satisfaccion', <String, dynamic>{
      'p_desde': _dia(desde),
      'p_hasta': _dia(hasta),
    });
    if (res is! Map<String, dynamic>) {
      throw const EncuestaSatisfaccionException('Respuesta inesperada del informe de satisfacción');
    }
    return InformeSatisfaccionSupabaseModel.fromJson(res).toEntity();
  }
}
