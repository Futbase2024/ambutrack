import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../usuario_roles_contract.dart';

/// Implementación Supabase de los roles adicionales.
///
/// La escritura pasa por `fn_guardar_roles_adicionales`, que exige rol admin y
/// misma empresa; la RLS de `usuario_roles` limita la lectura.
class SupabaseUsuarioRolesDataSource implements UsuarioRolesDataSource {
  SupabaseUsuarioRolesDataSource({SupabaseClient? supabase}) : _supabase = supabase ?? Supabase.instance.client;

  final SupabaseClient _supabase;

  static const String _select = 'user_id, roles!inner(nombre)';

  @override
  Future<Map<String, List<String>>> getAdicionalesPorUsuario() async {
    try {
      final List<Map<String, dynamic>> filas = await _supabase.from('usuario_roles').select(_select);
      final Map<String, List<String>> resultado = <String, List<String>>{};
      for (final Map<String, dynamic> fila in filas) {
        final String? rol = _nombreRol(fila);
        if (rol != null) {
          resultado.putIfAbsent(fila['user_id'] as String, () => <String>[]).add(rol);
        }
      }
      return resultado;
    } catch (e) {
      debugPrint('❌ UsuarioRolesDataSource: error al leer roles adicionales: $e');
      throw Exception('Error al cargar los roles adicionales: $e');
    }
  }

  @override
  Future<List<String>> getAdicionales(String usuarioId) async {
    try {
      final List<Map<String, dynamic>> filas =
          await _supabase.from('usuario_roles').select(_select).eq('user_id', usuarioId);
      return filas.map(_nombreRol).whereType<String>().toList();
    } catch (e) {
      debugPrint('❌ UsuarioRolesDataSource: error al leer roles de $usuarioId: $e');
      throw Exception('Error al cargar los roles adicionales: $e');
    }
  }

  @override
  Future<List<String>> guardarAdicionales(String usuarioId, List<String> roles) async {
    try {
      final dynamic data = await _supabase.rpc<dynamic>(
        'fn_guardar_roles_adicionales',
        params: <String, dynamic>{'p_usuario_id': usuarioId, 'p_roles': roles},
      );
      debugPrint('✅ UsuarioRolesDataSource: roles de $usuarioId → $data');
      return data is List ? data.whereType<String>().toList() : const <String>[];
    } catch (e) {
      debugPrint('❌ UsuarioRolesDataSource: error al guardar roles de $usuarioId: $e');
      throw Exception('Error al guardar los roles adicionales: $e');
    }
  }

  static String? _nombreRol(Map<String, dynamic> fila) {
    final Object? rol = fila['roles'];
    return rol is Map<String, dynamic> ? rol['nombre'] as String? : null;
  }
}
