import 'package:supabase_flutter/supabase_flutter.dart';

import '../../entities/repuesto_taller_entity.dart';
import '../../models/repuesto_taller_supabase_model.dart';
import '../../repuestos_taller_contract.dart';

/// Implementación Supabase del catálogo de repuestos del taller
class SupabaseRepuestosTallerDataSource implements RepuestosTallerDataSource {
  SupabaseRepuestosTallerDataSource({SupabaseClient? supabase})
      : _supabase = supabase ?? Supabase.instance.client;

  static const String _tabla = 'trepuestos_taller';

  final SupabaseClient _supabase;

  RepuestoTallerEntity _toEntity(Map<String, dynamic> json) =>
      RepuestoTallerSupabaseModel.fromJson(json).toEntity();

  @override
  Future<List<RepuestoTallerEntity>> getAll() async {
    try {
      final List<Map<String, dynamic>> data =
          await _supabase.from(_tabla).select().order('nombre', ascending: true);
      return data.map(_toEntity).toList();
    } catch (e) {
      throw Exception('Error al obtener repuestos: $e');
    }
  }

  @override
  Future<RepuestoTallerEntity> create(RepuestoTallerEntity entity) async {
    try {
      final Map<String, dynamic> data = await _supabase
          .from(_tabla)
          .insert(RepuestoTallerSupabaseModel.fromEntity(entity).toJson())
          .select()
          .single();
      return _toEntity(data);
    } catch (e) {
      throw Exception('Error al crear repuesto: $e');
    }
  }

  @override
  Future<RepuestoTallerEntity> update(RepuestoTallerEntity entity) async {
    try {
      final Map<String, dynamic> json = RepuestoTallerSupabaseModel.fromEntity(entity).toJson()
        ..remove('id')
        ..remove('empresa_id');
      final Map<String, dynamic> data =
          await _supabase.from(_tabla).update(json).eq('id', entity.id).select().single();
      return _toEntity(data);
    } catch (e) {
      throw Exception('Error al actualizar repuesto: $e');
    }
  }

  @override
  Future<void> delete(String id) async {
    try {
      await _supabase.from(_tabla).delete().eq('id', id);
    } catch (e) {
      throw Exception('Error al eliminar repuesto: $e');
    }
  }
}
