import 'package:supabase_flutter/supabase_flutter.dart';

import '../../control_horario_contract.dart';
import '../../entities/control_horario_accion_entity.dart';
import '../../models/control_horario_accion_supabase_model.dart';

/// Implementación Supabase de `control_horario_acciones`
class SupabaseControlHorarioDataSource implements ControlHorarioDataSource {
  SupabaseControlHorarioDataSource({SupabaseClient? supabase, String tableName = 'control_horario_acciones'})
      : _supabase = supabase ?? Supabase.instance.client,
        _tableName = tableName;

  final SupabaseClient _supabase;
  final String _tableName;

  static String _dia(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  Future<List<ControlHorarioAccionEntity>> getByRango({required DateTime desde, required DateTime hasta}) async {
    try {
      final List<Map<String, dynamic>> response = await _supabase
          .from(_tableName)
          .select()
          .gte('fecha', _dia(desde))
          .lte('fecha', _dia(hasta))
          .order('created_at');
      return response.map(ControlHorarioAccionSupabaseModel.fromJson).toList();
    } catch (e) {
      throw Exception('Error al obtener acciones de control horario: $e');
    }
  }

  @override
  Future<ControlHorarioAccionEntity> registrar(ControlHorarioAccionEntity accion) async {
    try {
      final Map<String, dynamic> response = await _supabase
          .from(_tableName)
          .insert(ControlHorarioAccionSupabaseModel.toInsertJson(accion))
          .select()
          .single();
      return ControlHorarioAccionSupabaseModel.fromJson(response);
    } catch (e) {
      throw Exception('Error al registrar acción de control horario: $e');
    }
  }
}
