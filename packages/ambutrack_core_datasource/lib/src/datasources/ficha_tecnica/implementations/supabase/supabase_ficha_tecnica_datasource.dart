import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../entities/lectura_ficha_tecnica_entity.dart';
import '../../ficha_tecnica_contract.dart';
import '../../models/lectura_ficha_tecnica_model.dart';

/// Implementación Supabase de la lectura de fichas técnicas
class SupabaseFichaTecnicaDataSource implements FichaTecnicaDataSource {
  SupabaseFichaTecnicaDataSource({SupabaseClient? supabase}) : _supabase = supabase ?? Supabase.instance.client;

  final SupabaseClient _supabase;

  static const String _funcion = 'leer-ficha-tecnica';

  @override
  Future<LecturaFichaTecnicaEntity> leer(DocumentoFichaTecnica documento) async {
    try {
      debugPrint('📄 FichaTecnicaDataSource: leyendo ${documento.nombre ?? documento.mediaType} con IA');
      final FunctionResponse res = await _supabase.functions.invoke(
        _funcion,
        body: <String, dynamic>{
          'documento': <String, dynamic>{'media_type': documento.mediaType, 'data': base64Encode(documento.bytes)},
        },
      );
      final Object? data = res.data;
      if (data is! Map<String, dynamic>) {
        throw const FichaTecnicaException('Respuesta inesperada al leer la ficha técnica');
      }
      return LecturaFichaTecnicaModel(data).toEntity();
    } on FunctionException catch (e) {
      final Object? details = e.details;
      final String mensaje = switch (e.status) {
        _ when details is Map && details['error'] is String => details['error'] as String,
        0 || 404 => 'El servicio de lectura con IA no está disponible. '
            'Comprueba la conexión o avisa al administrador (función $_funcion).',
        _ => 'No se pudo leer la ficha técnica (${e.status})',
      };
      debugPrint('❌ FichaTecnicaDataSource.leer: $mensaje');
      throw FichaTecnicaException(mensaje);
    }
  }
}
