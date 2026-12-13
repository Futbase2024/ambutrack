import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../traslados/entities/ubicacion_entity.dart';
import '../../entities/incidencia_traslado_entity.dart';
import '../../entities/incidencia_traslado_enums.dart';
import '../../entities/motivo_incidencia_traslado_entity.dart';
import '../../incidencias_traslado_contract.dart';
import '../../models/incidencia_traslado_supabase_model.dart';
import '../../models/motivo_incidencia_traslado_supabase_model.dart';

/// Implementación Supabase de [IncidenciasTrasladoDataSource]
///
/// Escrituras de incidencias SIEMPRE vía RPC (validan permisos y avisan).
class SupabaseIncidenciasTrasladoDataSource implements IncidenciasTrasladoDataSource {
  SupabaseIncidenciasTrasladoDataSource({SupabaseClient? supabase})
      : _supabase = supabase ?? Supabase.instance.client;

  final SupabaseClient _supabase;
  final List<RealtimeChannel> _canales = <RealtimeChannel>[];

  static const String _tabla = 'traslados_incidencias';
  static const String _tablaMotivos = 'tmotivos_incidencia_traslado';
  static const List<String> _pendientes = <String>['abierta', 'atendida'];

  // ───────────── Catálogo ─────────────

  @override
  Future<List<MotivoIncidenciaTrasladoEntity>> getMotivos({bool soloActivos = true}) async {
    try {
      PostgrestFilterBuilder<List<Map<String, dynamic>>> query =
          _supabase.from(_tablaMotivos).select();
      if (soloActivos) query = query.eq('activo', true);
      final List<Map<String, dynamic>> data = await query.order('orden').order('mensaje');
      return data.map((Map<String, dynamic> j) => MotivoIncidenciaTrasladoSupabaseModel.fromJson(j).toEntity()).toList();
    } catch (e) {
      debugPrint('❌ IncidenciasTrasladoDataSource.getMotivos: $e');
      rethrow;
    }
  }

  @override
  Future<MotivoIncidenciaTrasladoEntity> createMotivo(MotivoIncidenciaTrasladoEntity motivo) async {
    final Map<String, dynamic> data = await _supabase
        .from(_tablaMotivos)
        .insert(MotivoIncidenciaTrasladoSupabaseModel.fromEntity(motivo).toWriteJson())
        .select()
        .single();
    return MotivoIncidenciaTrasladoSupabaseModel.fromJson(data).toEntity();
  }

  @override
  Future<MotivoIncidenciaTrasladoEntity> updateMotivo(MotivoIncidenciaTrasladoEntity motivo) async {
    final Map<String, dynamic> json = MotivoIncidenciaTrasladoSupabaseModel.fromEntity(motivo).toWriteJson()
      ..remove('id')
      ..['updated_at'] = DateTime.now().toUtc().toIso8601String();
    final Map<String, dynamic> data =
        await _supabase.from(_tablaMotivos).update(json).eq('id', motivo.id).select().single();
    return MotivoIncidenciaTrasladoSupabaseModel.fromJson(data).toEntity();
  }

  @override
  Future<void> deleteMotivo(String id) async {
    await _supabase.from(_tablaMotivos).delete().eq('id', id);
  }

  // ───────────── Conductor ─────────────

  @override
  Future<String> reportar({
    required String id,
    required String trasladoId,
    required String motivoId,
    String? nota,
    UbicacionEntity? ubicacion,
    DateTime? fechaReporte,
  }) async {
    debugPrint('📦 IncidenciasTrasladoDataSource: reportando incidencia $id del traslado $trasladoId');
    final dynamic res = await _supabase.rpc<dynamic>('fn_reportar_incidencia_traslado', params: <String, dynamic>{
      'p_id': id,
      'p_traslado_id': trasladoId,
      'p_motivo_id': motivoId,
      'p_nota': nota,
      'p_ubicacion': ubicacion?.toJson(),
      'p_fecha_reporte': (fechaReporte ?? DateTime.now()).toUtc().toIso8601String(),
    });
    return '${res ?? id}';
  }

  @override
  Future<void> actualizarPorConductor({
    required String incidenciaId,
    required String motivoId,
    String? nota,
  }) async {
    debugPrint('📦 IncidenciasTrasladoDataSource: conductor edita $incidenciaId');
    await _supabase.rpc<dynamic>('fn_actualizar_incidencia_traslado_conductor', params: <String, dynamic>{
      'p_incidencia_id': incidenciaId,
      'p_motivo_id': motivoId,
      'p_nota': nota,
    });
  }

  @override
  Future<void> cerrarPorConductor(String incidenciaId) async {
    await _supabase.rpc<dynamic>(
      'fn_cerrar_incidencia_traslado_conductor',
      params: <String, dynamic>{'p_incidencia_id': incidenciaId},
    );
  }

  // ───────────── Coordinación ─────────────

  @override
  Future<void> resolver({
    required String incidenciaId,
    required ResolucionIncidenciaTraslado resolucion,
    String? mensaje,
    bool incluirVuelta = false,
    String? nuevaHora,
  }) async {
    debugPrint('📦 IncidenciasTrasladoDataSource: resolviendo $incidenciaId → ${resolucion.value}');
    await _supabase.rpc<dynamic>('fn_resolver_incidencia_traslado', params: <String, dynamic>{
      'p_incidencia_id': incidenciaId,
      'p_resolucion': resolucion.value,
      'p_mensaje': mensaje,
      'p_incluir_vuelta': incluirVuelta,
      'p_nueva_hora': nuevaHora,
    });
  }

  @override
  Future<String> registrarPorCoordinacion({
    required String id,
    required String trasladoId,
    required String motivoId,
    String? nota,
  }) async {
    debugPrint('📦 IncidenciasTrasladoDataSource: coordinación registra $id en $trasladoId');
    final dynamic res = await _supabase.rpc<dynamic>(
      'fn_registrar_incidencia_traslado_coordinacion',
      params: <String, dynamic>{
        'p_id': id,
        'p_traslado_id': trasladoId,
        'p_motivo_id': motivoId,
        'p_nota': nota,
      },
    );
    return '${res ?? id}';
  }

  @override
  Future<void> marcarComoError({required String incidenciaId, String? motivo}) async {
    debugPrint('📦 IncidenciasTrasladoDataSource: $incidenciaId registrada por error');
    await _supabase.rpc<dynamic>('fn_marcar_incidencia_traslado_error', params: <String, dynamic>{
      'p_incidencia_id': incidenciaId,
      'p_motivo': motivo,
    });
  }

  @override
  Future<void> actualizarPorCoordinacion({
    required String incidenciaId,
    required String motivoId,
    String? nota,
  }) async {
    debugPrint('📦 IncidenciasTrasladoDataSource: coordinación edita $incidenciaId');
    await _supabase.rpc<dynamic>('fn_actualizar_incidencia_traslado_coordinacion', params: <String, dynamic>{
      'p_incidencia_id': incidenciaId,
      'p_motivo_id': motivoId,
      'p_nota': nota,
    });
  }

  @override
  Future<({int restaurados, int omitidos})> revertir({required String incidenciaId, String? motivo}) async {
    debugPrint('📦 IncidenciasTrasladoDataSource: revirtiendo $incidenciaId');
    final dynamic res = await _supabase.rpc<dynamic>('fn_revertir_incidencia_traslado', params: <String, dynamic>{
      'p_incidencia_id': incidenciaId,
      'p_motivo': motivo,
    });
    final Map<String, dynamic> m = res is Map<String, dynamic> ? res : <String, dynamic>{};
    return (
      restaurados: (m['restaurados'] as num?)?.toInt() ?? 0,
      omitidos: (m['omitidos'] as num?)?.toInt() ?? 0,
    );
  }

  // ───────────── Consultas ─────────────

  @override
  Future<List<IncidenciaTrasladoEntity>> getPendientes() async {
    final List<Map<String, dynamic>> data = await _supabase
        .from(_tabla)
        .select(IncidenciaTrasladoSupabaseModel.selectConTraslado)
        .inFilter('estado', _pendientes)
        .order('fecha_reporte', ascending: true);
    return _mapear(data);
  }

  @override
  Future<List<IncidenciaTrasladoEntity>> getByTraslado(String trasladoId) async {
    final List<Map<String, dynamic>> data = await _supabase
        .from(_tabla)
        .select(IncidenciaTrasladoSupabaseModel.selectConTraslado)
        .eq('traslado_id', trasladoId)
        .order('fecha_reporte', ascending: false);
    return _mapear(data);
  }

  @override
  Future<List<IncidenciaTrasladoEntity>> getByRangoFechas({
    required DateTime desde,
    required DateTime hasta,
  }) async {
    final List<Map<String, dynamic>> data = await _supabase
        .from(_tabla)
        .select(IncidenciaTrasladoSupabaseModel.selectConTraslado)
        .gte('fecha_reporte', desde.toUtc().toIso8601String())
        .lt('fecha_reporte', hasta.toUtc().toIso8601String())
        .order('fecha_reporte', ascending: false);
    return _mapear(data);
  }

  @override
  Stream<List<IncidenciaTrasladoEntity>> watchPendientes() {
    late final StreamController<List<IncidenciaTrasladoEntity>> controller;
    RealtimeChannel? canal;

    Future<void> recargar() async {
      try {
        final List<IncidenciaTrasladoEntity> lista = await getPendientes();
        if (!controller.isClosed) controller.add(lista);
      } catch (e) {
        debugPrint('❌ IncidenciasTrasladoDataSource.watchPendientes: $e');
        if (!controller.isClosed) controller.addError(e);
      }
    }

    controller = StreamController<List<IncidenciaTrasladoEntity>>(
      onListen: () {
        unawaited(recargar());
        canal = _supabase
            .channel('incidencias_traslado:${DateTime.now().microsecondsSinceEpoch}')
            .onPostgresChanges(
              event: PostgresChangeEvent.all,
              schema: 'public',
              table: _tabla,
              callback: (_) => unawaited(recargar()),
            )
            .subscribe();
        _canales.add(canal!);
      },
      onCancel: () async {
        final RealtimeChannel? c = canal;
        if (c != null) {
          _canales.remove(c);
          await _supabase.removeChannel(c);
        }
        await controller.close();
      },
    );
    return controller.stream;
  }

  @override
  Future<void> dispose() async {
    for (final RealtimeChannel c in List<RealtimeChannel>.of(_canales)) {
      await _supabase.removeChannel(c);
    }
    _canales.clear();
  }

  List<IncidenciaTrasladoEntity> _mapear(List<Map<String, dynamic>> data) {
    return data.map((Map<String, dynamic> j) => IncidenciaTrasladoSupabaseModel.fromJson(j).toEntity()).toList();
  }
}
