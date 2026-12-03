import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../alertas_mantenimiento_contract.dart';
import '../../entities/alerta_mantenimiento_entity.dart';
import '../../models/alerta_mantenimiento_supabase_model.dart';

/// Implementación Supabase del datasource de alertas de mantenimiento.
///
/// La tabla solo se lee; los cambios pasan por funciones de la BD que validan
/// el rol y las transiciones.
class SupabaseAlertasMantenimientoDataSource implements AlertasMantenimientoDataSource {
  SupabaseAlertasMantenimientoDataSource({SupabaseClient? supabase}) : _supabase = supabase ?? Supabase.instance.client;

  final SupabaseClient _supabase;

  static const String _tabla = 'talertas_mantenimiento';

  @override
  Future<void> refrescar() async {
    try {
      final Object? resultado = await _supabase.rpc<Object?>('fn_refrescar_alertas_mantenimiento');
      debugPrint('🔔 AlertasMantenimientoDataSource: refresco $resultado');
    } catch (e) {
      throw Exception('Error al recalcular las alertas de mantenimiento: $e');
    }
  }

  @override
  Future<List<AlertaMantenimientoEntity>> getAll({DateTime? resueltasDesde}) async {
    try {
      final PostgrestFilterBuilder<List<Map<String, dynamic>>> query =
          _supabase.from(_tabla).select(AlertaMantenimientoSupabaseModel.select);
      final List<Map<String, dynamic>> response = resueltasDesde == null
          ? await query.neq('estado', 'resuelta')
          : await query.or(
              'estado.neq.resuelta,resuelta_at.gte.${resueltasDesde.toUtc().toIso8601String()}',
            );
      return response
          .map((Map<String, dynamic> json) => AlertaMantenimientoSupabaseModel.fromJson(json).toEntity())
          .toList();
    } catch (e) {
      throw Exception('Error al obtener las alertas de mantenimiento: $e');
    }
  }

  Future<void> _gestionar(String id, String accion, {DateTime? hasta, String? nota}) async {
    try {
      await _supabase.rpc<void>('fn_gestionar_alerta_mantenimiento', params: <String, dynamic>{
        'p_id': id,
        'p_accion': accion,
        'p_hasta': hasta == null ? null : _soloFecha(hasta),
        'p_nota': nota,
      });
    } catch (e) {
      throw Exception('Error al actualizar la alerta: $e');
    }
  }

  static String _soloFecha(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  Future<void> marcarVista(String id) => _gestionar(id, 'vista');

  @override
  Future<void> posponer(String id, DateTime hasta, {String? nota}) =>
      _gestionar(id, 'posponer', hasta: hasta, nota: nota);

  @override
  Future<void> reactivar(String id) => _gestionar(id, 'reactivar');

  @override
  Future<void> guardarNota(String id, String? nota) => _gestionar(id, 'nota', nota: nota ?? '');
}
