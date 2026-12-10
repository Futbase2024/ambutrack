import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../entities/cuadrante_jefatura_entity.dart';
import '../../entities/fichaje_jefatura_entity.dart';
import '../../entities/personal_estado_entity.dart';
import '../../entities/resumen_jefe_personal_entity.dart';
import '../../entities/solicitud_personal_entity.dart';
import '../../jefatura_personal_contract.dart';
import '../../models/jefatura_personal_supabase_models.dart';

/// Implementación Supabase del modo Jefe de Personal (RPC `fn_jp_*`)
class SupabaseJefaturaPersonalDataSource implements JefaturaPersonalDataSource {
  SupabaseJefaturaPersonalDataSource({SupabaseClient? supabase}) : _supabase = supabase ?? Supabase.instance.client;

  final SupabaseClient _supabase;

  Future<dynamic> _rpc(String fn, [Map<String, dynamic>? params]) async {
    try {
      return await _supabase.rpc<dynamic>(fn, params: params);
    } on PostgrestException catch (e) {
      debugPrint('❌ JefaturaPersonalDataSource.$fn: ${e.message}');
      throw Exception(e.message);
    }
  }

  static List<Map<String, dynamic>> _filas(dynamic data) =>
      data is List ? data.whereType<Map<String, dynamic>>().toList() : const <Map<String, dynamic>>[];

  static Map<String, dynamic> _objeto(dynamic data) => data is Map<String, dynamic> ? data : <String, dynamic>{};

  static String _fecha(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  Future<ResumenJefePersonalEntity> getResumen() async {
    final dynamic data = await _rpc('fn_jp_resumen');
    return ResumenJefePersonalSupabaseModel.fromJson(_objeto(data)).toEntity();
  }

  @override
  Future<List<SolicitudPersonalEntity>> getSolicitudes(EstadoSolicitudPersonal estado) async {
    final dynamic data = await _rpc('fn_jp_solicitudes', <String, dynamic>{'p_estado': estado.valor});
    return _filas(data).map((Map<String, dynamic> j) => SolicitudPersonalSupabaseModel.fromJson(j).toEntity()).toList();
  }

  @override
  Future<void> resolverSolicitud({
    required TipoSolicitudPersonal tipo,
    required String id,
    required bool aprobar,
    String? motivo,
  }) async {
    debugPrint('📝 JefaturaPersonalDataSource: ${aprobar ? 'aprobar' : 'rechazar'} ${tipo.valor} $id');
    await _rpc('fn_jp_resolver_solicitud', <String, dynamic>{
      'p_tipo': tipo.valor,
      'p_id': id,
      'p_aprobar': aprobar,
      'p_motivo': motivo,
    });
  }

  @override
  Future<List<PersonalEstadoEntity>> getPlantilla() async {
    final dynamic data = await _rpc('fn_jp_estado_personal');
    return _filas(data).map((Map<String, dynamic> j) => PersonalEstadoSupabaseModel.fromJson(j).toEntity()).toList();
  }

  @override
  Future<FichaPersonalJefaturaEntity> getFichaPersonal(String personalId) async {
    final dynamic data = await _rpc('fn_jp_ficha_personal', <String, dynamic>{'p_personal_id': personalId});
    return FichaPersonalJefaturaSupabaseModel.fromJson(_objeto(data)).toEntity();
  }

  @override
  Future<List<CoberturaFranjaEntity>> getCuadrante(DateTime fecha) async {
    final dynamic data = await _rpc('fn_jp_cuadrante', <String, dynamic>{'p_fecha': _fecha(fecha)});
    return _filas(data).map((Map<String, dynamic> j) => CoberturaFranjaSupabaseModel.fromJson(j).toEntity()).toList();
  }

  @override
  Future<List<FichajeJefaturaEntity>> getFichajes() async {
    final dynamic data = await _rpc('fn_jp_fichajes');
    return _filas(data).map((Map<String, dynamic> j) => FichajeJefaturaSupabaseModel.fromJson(j).toEntity()).toList();
  }

  @override
  Future<void> resolverFichaje({
    required String inicioId,
    required AccionFichajeJefatura accion,
    String? motivo,
    DateTime? horaSalida,
  }) async {
    debugPrint('📝 JefaturaPersonalDataSource: ${accion.valor} fichaje $inicioId');
    await _rpc('fn_jp_resolver_fichaje', <String, dynamic>{
      'p_inicio_id': inicioId,
      'p_accion': accion.valor,
      'p_motivo': motivo,
      'p_hora_salida': horaSalida?.toUtc().toIso8601String(),
    });
  }
}
