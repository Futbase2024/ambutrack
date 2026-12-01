import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../entities/preferencia_rejilla_entity.dart';
import '../../models/preferencia_rejilla_supabase_model.dart';
import '../../preferencias_rejilla_contract.dart';

/// Implementación Supabase de [PreferenciasRejillaDataSource]
///
/// RLS limita cada fila a su usuario (`user_id = auth.uid()`).
class SupabasePreferenciasRejillaDataSource implements PreferenciasRejillaDataSource {
  SupabasePreferenciasRejillaDataSource({SupabaseClient? supabase}) : _supabase = supabase ?? Supabase.instance.client;

  static const String _table = 'user_grid_preferences';

  final SupabaseClient _supabase;

  String? get _userId => _supabase.auth.currentUser?.id;

  @override
  Future<PreferenciaRejillaEntity?> get(String gridKey) async {
    final String? userId = _userId;
    if (userId == null) {
      return null;
    }
    final Map<String, dynamic>? row = await _supabase
        .from(_table)
        .select('grid_key, config, updated_at')
        .eq('user_id', userId)
        .eq('grid_key', gridKey)
        .maybeSingle();
    return row == null ? null : PreferenciaRejillaSupabaseModel.fromJson(row).toEntity();
  }

  @override
  Future<void> save(PreferenciaRejillaEntity preferencia) async {
    final String? userId = _userId;
    if (userId == null) {
      return;
    }
    debugPrint('💾 PreferenciasRejilla: guardando "${preferencia.gridKey}"');
    await _supabase.from(_table).upsert(
      <String, dynamic>{
        ...PreferenciaRejillaSupabaseModel.fromEntity(preferencia).toJson(),
        'user_id': userId,
      },
      onConflict: 'user_id,grid_key',
    );
  }

  @override
  Future<void> delete(String gridKey) async {
    final String? userId = _userId;
    if (userId == null) {
      return;
    }
    await _supabase.from(_table).delete().eq('user_id', userId).eq('grid_key', gridKey);
  }
}
