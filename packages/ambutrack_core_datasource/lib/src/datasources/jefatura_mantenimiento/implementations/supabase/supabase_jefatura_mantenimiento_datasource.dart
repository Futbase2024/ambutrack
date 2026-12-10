import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../entities/cambio_estado_incidencia_entity.dart';
import '../../entities/cita_mantenimiento_entity.dart';
import '../../entities/movimiento_almacen_entity.dart';
import '../../jefatura_mantenimiento_contract.dart';
import '../../models/jefatura_mantenimiento_supabase_models.dart';

/// Implementación Supabase del modo Jefe de Mantenimiento (RPC `fn_jm_*`)
class SupabaseJefaturaMantenimientoDataSource implements JefaturaMantenimientoDataSource {
  SupabaseJefaturaMantenimientoDataSource({SupabaseClient? supabase})
    : _supabase = supabase ?? Supabase.instance.client;

  final SupabaseClient _supabase;

  Future<dynamic> _rpc(String fn, [Map<String, dynamic>? params]) async {
    try {
      return await _supabase.rpc<dynamic>(fn, params: params);
    } on PostgrestException catch (e) {
      debugPrint('❌ JefaturaMantenimientoDataSource.$fn: ${e.message}');
      throw Exception(e.message);
    }
  }

  static List<Map<String, dynamic>> _filas(dynamic data) =>
      data is List ? data.whereType<Map<String, dynamic>>().toList() : const <Map<String, dynamic>>[];

  static String _dia(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  Future<List<CitaMantenimientoEntity>> getAgenda({required DateTime desde, required DateTime hasta}) async {
    final dynamic data = await _rpc('fn_jm_agenda', <String, dynamic>{'p_desde': _dia(desde), 'p_hasta': _dia(hasta)});
    return _filas(data).map((Map<String, dynamic> j) => CitaMantenimientoSupabaseModel.fromJson(j).toEntity()).toList();
  }

  @override
  Future<String> programarCita({
    required String vehiculoId,
    required TipoCitaMantenimiento tipo,
    required DateTime inicio,
    required DateTime fin,
    String? tallerId,
    String? lugar,
    String? descripcion,
    bool avisarTrafico = true,
  }) async {
    debugPrint('📝 JefaturaMantenimientoDataSource: programar ${tipo.valor} $vehiculoId (aviso: $avisarTrafico)');
    final dynamic id = await _rpc('fn_jm_programar_cita', <String, dynamic>{
      'p_vehiculo_id': vehiculoId,
      'p_tipo': tipo.valor,
      'p_inicio': inicio.toUtc().toIso8601String(),
      'p_fin': fin.toUtc().toIso8601String(),
      'p_taller_id': tallerId,
      'p_lugar': lugar,
      'p_descripcion': descripcion,
      'p_avisar_trafico': avisarTrafico,
    });
    return id?.toString() ?? '';
  }

  @override
  Future<List<CambioEstadoIncidenciaEntity>> getHistorialIncidencia(String incidenciaId) async {
    final dynamic data = await _rpc('fn_jm_historial_incidencia', <String, dynamic>{'p_incidencia_id': incidenciaId});
    return _filas(
      data,
    ).map((Map<String, dynamic> j) => CambioEstadoIncidenciaSupabaseModel.fromJson(j).toEntity()).toList();
  }

  @override
  Future<List<MovimientoAlmacenEntity>> getMovimientosAlmacen({int limite = 20}) async {
    try {
      final List<Map<String, dynamic>> data = await _supabase
          .from('movimientos_stock')
          .select(MovimientoAlmacenSupabaseModel.select)
          .or('id_almacen_origen.not.is.null,id_almacen_destino.not.is.null')
          .order('created_at', ascending: false)
          .limit(limite);
      return data.map((Map<String, dynamic> j) => MovimientoAlmacenSupabaseModel.fromJson(j).toEntity()).toList();
    } on PostgrestException catch (e) {
      debugPrint('❌ JefaturaMantenimientoDataSource.getMovimientosAlmacen: ${e.message}');
      throw Exception(e.message);
    }
  }
}
