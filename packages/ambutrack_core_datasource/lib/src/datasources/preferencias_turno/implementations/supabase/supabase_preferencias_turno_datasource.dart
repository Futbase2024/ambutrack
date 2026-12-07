import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../entities/preferencia_turno_entity.dart';
import '../../models/preferencia_turno_supabase_model.dart';
import '../../preferencias_turno_contract.dart';

/// Implementación Supabase de [PreferenciasTurnoDataSource]
///
/// RLS: lee el propio empleado y quien puede ver personal; escriben admin y jefe de personal.
class SupabasePreferenciasTurnoDataSource implements PreferenciasTurnoDataSource {
  SupabasePreferenciasTurnoDataSource({SupabaseClient? supabase}) : _supabase = supabase ?? Supabase.instance.client;

  static const String _table = 'tpreferencias_turno_personal';

  final SupabaseClient _supabase;

  @override
  Future<List<PreferenciaTurnoEntity>> getAll() async {
    final List<Map<String, dynamic>> rows = await _supabase.from(_table).select();
    debugPrint('📋 PreferenciasTurno: ${rows.length} cargadas');
    return rows.map((Map<String, dynamic> r) => PreferenciaTurnoSupabaseModel.fromJson(r).toEntity()).toList();
  }

  @override
  Future<PreferenciaTurnoEntity?> getByPersonal(String personalId) async {
    final Map<String, dynamic>? row = await _supabase.from(_table).select().eq('personal_id', personalId).maybeSingle();
    return row == null ? null : PreferenciaTurnoSupabaseModel.fromJson(row).toEntity();
  }

  @override
  Future<PreferenciaTurnoEntity> save(PreferenciaTurnoEntity preferencia) async {
    debugPrint('💾 PreferenciasTurno: guardando las de ${preferencia.personalId}');
    final Map<String, dynamic> row = await _supabase
        .from(_table)
        .upsert(PreferenciaTurnoSupabaseModel.fromEntity(preferencia).toJson(), onConflict: 'personal_id')
        .select()
        .single();
    return PreferenciaTurnoSupabaseModel.fromJson(row).toEntity();
  }

  @override
  Future<void> deleteByPersonal(String personalId) async {
    debugPrint('🗑️ PreferenciasTurno: borrando las de $personalId');
    await _supabase.from(_table).delete().eq('personal_id', personalId);
  }
}
