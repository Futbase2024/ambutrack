import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../cima_contract.dart';
import '../../entities/presentacion_cima_entity.dart';
import '../../models/presentacion_cima_model.dart';

/// CIMA a través de la función de Supabase `cima-medicamento`
class SupabaseCimaDataSource implements CimaDataSource {
  SupabaseCimaDataSource({SupabaseClient? supabase}) : _supabase = supabase ?? Supabase.instance.client;

  final SupabaseClient _supabase;

  static const String _funcion = 'cima-medicamento';

  @override
  Future<List<PresentacionCimaEntity>> buscarPorCn(String codigoNacional) =>
      _consultar(<String, dynamic>{'cn': codigoNacional});

  @override
  Future<List<PresentacionCimaEntity>> buscarPorNombre(String nombre) =>
      _consultar(<String, dynamic>{'nombre': nombre.trim()});

  Future<List<PresentacionCimaEntity>> _consultar(Map<String, dynamic> body) async {
    try {
      debugPrint('💊 CimaDataSource: consultando $body');
      final FunctionResponse res = await _supabase.functions.invoke(_funcion, body: body);
      final Object? data = res.data;
      final Object? lista = data is Map<String, dynamic> ? data['presentaciones'] : null;
      if (lista is! List) {
        throw const CimaException('Respuesta inesperada de CIMA');
      }
      return lista
          .whereType<Map<String, dynamic>>()
          .map((Map<String, dynamic> j) => PresentacionCimaModel(j).toEntity())
          .toList();
    } on FunctionException catch (e) {
      final Object? details = e.details;
      final String mensaje = switch (e.status) {
        _ when details is Map && details['error'] is String => details['error'] as String,
        0 || 404 => 'No se puede consultar CIMA ahora mismo. Comprueba la conexión (función $_funcion).',
        _ => 'No se pudo consultar CIMA (${e.status})',
      };
      debugPrint('❌ CimaDataSource: $mensaje');
      throw CimaException(mensaje);
    }
  }
}
