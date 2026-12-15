import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../entities/importacion_personal_entity.dart';
import '../../importacion_personal_contract.dart';
import '../../models/importacion_personal_supabase_model.dart';

/// Implementación Supabase de la importación de personal
class SupabaseImportacionPersonalDataSource implements ImportacionPersonalDataSource {
  SupabaseImportacionPersonalDataSource({SupabaseClient? supabase}) : _supabase = supabase ?? Supabase.instance.client;

  final SupabaseClient _supabase;

  static const String _funcion = 'leer-listado-personal';

  @override
  Future<List<PersonalExistenteEntity>> getExistentes() async {
    try {
      debugPrint('📥 ImportacionPersonalDataSource: fichas existentes');
      final List<Map<String, dynamic>> filas =
          await _supabase.from('tpersonal').select(PersonalExistenteSupabaseModel.select).order('apellidos');
      return filas.map((Map<String, dynamic> j) => PersonalExistenteSupabaseModel(j).toEntity()).toList();
    } on PostgrestException catch (e) {
      debugPrint('❌ ImportacionPersonalDataSource.getExistentes: ${e.message}');
      throw ImportacionPersonalException(e.message);
    }
  }

  @override
  Future<LecturaListadoPersonalEntity> leerDocumento(DocumentoListadoPersonal documento) async {
    try {
      debugPrint('📄 ImportacionPersonalDataSource: leyendo ${documento.nombre ?? documento.mediaType} con IA');
      final FunctionResponse res = await _supabase.functions.invoke(
        _funcion,
        body: <String, dynamic>{
          'documento': <String, dynamic>{'media_type': documento.mediaType, 'data': base64Encode(documento.bytes)},
        },
      );
      final Object? data = res.data;
      if (data is! Map<String, dynamic>) {
        throw const ImportacionPersonalException('Respuesta inesperada al leer el listado');
      }
      return LecturaListadoPersonalModel(data).toEntity();
    } on FunctionException catch (e) {
      final Object? details = e.details;
      final String mensaje = switch (e.status) {
        _ when details is Map && details['error'] is String => details['error'] as String,
        0 || 404 => 'El servicio de lectura con IA no está disponible. '
            'Comprueba la conexión o avisa al administrador (función $_funcion).',
        _ => 'No se pudo leer el listado (${e.status})',
      };
      debugPrint('❌ ImportacionPersonalDataSource.leerDocumento: $mensaje');
      throw ImportacionPersonalException(mensaje);
    }
  }

  @override
  Future<ResultadoImportacionPersonal> importar(List<PersonaImportarEntity> personas) async {
    try {
      debugPrint('💾 ImportacionPersonalDataSource: importando ${personas.length} personas');
      final Object? res = await _supabase.rpc<Object?>(
        'fn_importar_personal',
        params: <String, dynamic>{
          'p_personas': personas
              .map((PersonaImportarEntity p) => PersonaImportarSupabaseModel(p).toJson())
              .toList(),
        },
      );
      if (res is! Map<String, dynamic>) {
        throw const ImportacionPersonalException('Respuesta inesperada al importar');
      }
      return ResultadoImportacionPersonalModel(res).toEntity();
    } on PostgrestException catch (e) {
      debugPrint('❌ ImportacionPersonalDataSource.importar: ${e.message}');
      throw ImportacionPersonalException(e.message);
    }
  }
}
