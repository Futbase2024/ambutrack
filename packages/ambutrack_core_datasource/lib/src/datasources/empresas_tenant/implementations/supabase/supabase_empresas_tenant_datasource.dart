import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../empresas_tenant_contract.dart';
import '../../entities/empresa_tenant_entity.dart';
import '../../entities/parametros_empresa_entity.dart';
import '../../models/empresa_tenant_supabase_model.dart';
import '../../models/parametros_empresa_supabase_model.dart';

/// Implementación Supabase de la tabla `empresas` + logos en Storage
class SupabaseEmpresasTenantDataSource implements EmpresasTenantDataSource {
  SupabaseEmpresasTenantDataSource({
    SupabaseClient? supabase,
    String tableName = 'empresas',
  })  : _supabase = supabase ?? Supabase.instance.client,
        _tableName = tableName;

  final SupabaseClient _supabase;
  final String _tableName;

  @override
  Future<List<EmpresaTenantEntity>> getAll() async {
    try {
      final List<Map<String, dynamic>> response =
          await _supabase.from(_tableName).select().order('nombre', ascending: true);
      return response
          .map((Map<String, dynamic> json) => EmpresaTenantSupabaseModel.fromJson(json).toEntity())
          .toList();
    } catch (e) {
      throw Exception('Error al obtener empresas: $e');
    }
  }

  @override
  Future<EmpresaTenantEntity?> getById(String id) async {
    try {
      final Map<String, dynamic>? response =
          await _supabase.from(_tableName).select().eq('id', id).maybeSingle();
      if (response == null) {
        return null;
      }
      return EmpresaTenantSupabaseModel.fromJson(response).toEntity();
    } catch (e) {
      throw Exception('Error al obtener empresa por ID: $e');
    }
  }

  static const String _bucketLogos = 'empresas-logos';

  @override
  Future<EmpresaTenantEntity> update(EmpresaTenantEntity empresa) async {
    try {
      final Map<String, dynamic> response = await _supabase
          .from(_tableName)
          .update(EmpresaTenantSupabaseModel.toUpdateJson(empresa))
          .eq('id', empresa.id)
          .select()
          .single();
      return EmpresaTenantSupabaseModel.fromJson(response).toEntity();
    } catch (e) {
      throw Exception('Error al actualizar la empresa: $e');
    }
  }

  @override
  Future<String> subirLogo({
    required String empresaId,
    required Uint8List bytes,
    required String extension,
  }) async {
    try {
      final String ext = extension.toLowerCase() == 'jpeg' ? 'jpg' : extension.toLowerCase();
      // Nombre único: evita que navegador/PDF sirvan un logo antiguo de caché
      final String path = '$empresaId/logo_${DateTime.now().millisecondsSinceEpoch}.$ext';
      await eliminarLogos(empresaId);
      await _supabase.storage.from(_bucketLogos).uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(contentType: ext == 'png' ? 'image/png' : 'image/jpeg', upsert: true),
          );
      return _supabase.storage.from(_bucketLogos).getPublicUrl(path);
    } catch (e) {
      throw Exception('Error al subir el logo: $e');
    }
  }

  @override
  Future<void> eliminarLogos(String empresaId) async {
    try {
      final List<FileObject> archivos = await _supabase.storage.from(_bucketLogos).list(path: empresaId);
      if (archivos.isEmpty) {
        return;
      }
      await _supabase.storage
          .from(_bucketLogos)
          .remove(archivos.map((FileObject f) => '$empresaId/${f.name}').toList());
    } catch (e) {
      throw Exception('Error al eliminar logos: $e');
    }
  }

  @override
  Future<bool> esSuperadmin() async {
    try {
      final dynamic response = await _supabase.rpc<dynamic>('fn_es_superadmin');
      return response == true;
    } catch (e) {
      throw Exception('Error al comprobar superadmin: $e');
    }
  }

  @override
  Future<void> cambiarEmpresaActiva(String empresaId) async {
    try {
      await _supabase.rpc<dynamic>(
        'fn_cambiar_empresa_activa',
        params: <String, dynamic>{'p_empresa_id': empresaId},
      );
    } catch (e) {
      throw Exception('Error al cambiar la empresa activa: $e');
    }
  }

  @override
  Future<String> altaEmpresa({
    required String nombre,
    String? cif,
    String? email,
    String? telefono,
    String? direccion,
  }) async {
    try {
      final dynamic response = await _supabase.rpc<dynamic>(
        'fn_alta_empresa',
        params: <String, dynamic>{
          'p_nombre': nombre,
          'p_cif': _vacioANull(cif),
          'p_email': _vacioANull(email),
          'p_telefono': _vacioANull(telefono),
          'p_direccion': _vacioANull(direccion),
        },
      );
      return response.toString();
    } catch (e) {
      throw Exception('Error al dar de alta la empresa: $e');
    }
  }

  /// Convierte textos vacíos en null para no guardar cadenas vacías
  static String? _vacioANull(String? valor) {
    final String? limpio = valor?.trim();
    return (limpio == null || limpio.isEmpty) ? null : limpio;
  }

  @override
  Future<ParametrosEmpresaEntity> getParametros() async {
    try {
      final dynamic r = await _supabase.rpc<dynamic>('fn_parametros_empresa');
      return ParametrosEmpresaSupabaseModel(r is Map<String, dynamic> ? r : const <String, dynamic>{}).toEntity();
    } on PostgrestException catch (e) {
      throw Exception(e.message);
    }
  }

  @override
  Future<ParametrosEmpresaEntity> guardarParametros(ParametrosEmpresaEntity parametros) async {
    try {
      final dynamic r = await _supabase.rpc<dynamic>(
        'fn_guardar_parametros_empresa',
        params: <String, dynamic>{'p_parametros': ParametrosEmpresaSupabaseModel.fromEntity(parametros).json},
      );
      return ParametrosEmpresaSupabaseModel(r is Map<String, dynamic> ? r : const <String, dynamic>{}).toEntity();
    } on PostgrestException catch (e) {
      throw Exception(e.message);
    }
  }
}
