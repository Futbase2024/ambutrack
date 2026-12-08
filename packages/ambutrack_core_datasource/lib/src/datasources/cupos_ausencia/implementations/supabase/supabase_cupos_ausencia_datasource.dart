import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../cupos_ausencia_contract.dart';
import '../../entities/cupo_ausencia_personal_entity.dart';
import '../../entities/saldo_ausencia_entity.dart';
import '../../models/cupos_ausencia_supabase_models.dart';

/// Implementación Supabase de [CuposAusenciaDataSource]
class SupabaseCuposAusenciaDataSource implements CuposAusenciaDataSource {
  SupabaseCuposAusenciaDataSource({SupabaseClient? supabaseClient})
      : _supabase = supabaseClient ?? Supabase.instance.client;

  final SupabaseClient _supabase;
  static const String _tabla = 'cupos_ausencia_personal';

  static String _fecha(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  Future<List<SaldoAusenciaEntity>> getSaldos({String? personalId, int? anio}) async {
    try {
      final dynamic respuesta = await _supabase.rpc<dynamic>(
        'fn_saldos_ausencia',
        params: <String, dynamic>{'p_personal_id': personalId, 'p_anio': anio},
      );
      final List<SaldoAusenciaEntity> saldos = (respuesta as List<dynamic>)
          .map((dynamic j) => SaldoAusenciaSupabaseModel.fromJson(j as Map<String, dynamic>).toEntity())
          .toList();
      debugPrint('📦 CuposAusenciaDS: ✅ ${saldos.length} saldos');
      return saldos;
    } catch (e) {
      debugPrint('📦 CuposAusenciaDS: ❌ Error al obtener saldos: $e');
      rethrow;
    }
  }

  @override
  Future<List<CupoAusenciaPersonalEntity>> getCuposPersonal({required String personalId, required int anio}) async {
    try {
      final List<Map<String, dynamic>> filas =
          await _supabase.from(_tabla).select().eq('id_personal', personalId).eq('anio', anio);
      return filas.map((Map<String, dynamic> j) => CupoAusenciaPersonalSupabaseModel.fromJson(j).toEntity()).toList();
    } catch (e) {
      debugPrint('📦 CuposAusenciaDS: ❌ Error al obtener cupos: $e');
      rethrow;
    }
  }

  @override
  Future<CupoAusenciaPersonalEntity> guardarCupo(CupoAusenciaPersonalEntity cupo) async {
    try {
      final Map<String, dynamic> fila = await _supabase
          .from(_tabla)
          .upsert(
            CupoAusenciaPersonalSupabaseModel(cupo).toJson(),
            onConflict: 'id_personal,id_tipo_ausencia,anio',
          )
          .select()
          .single();
      debugPrint('📦 CuposAusenciaDS: ✅ Cupo guardado (${cupo.anio}: ${cupo.dias} días)');
      return CupoAusenciaPersonalSupabaseModel.fromJson(fila).toEntity();
    } catch (e) {
      debugPrint('📦 CuposAusenciaDS: ❌ Error al guardar cupo: $e');
      rethrow;
    }
  }

  @override
  Future<void> eliminarCupo({required String personalId, required String idTipoAusencia, required int anio}) async {
    try {
      await _supabase
          .from(_tabla)
          .delete()
          .eq('id_personal', personalId)
          .eq('id_tipo_ausencia', idTipoAusencia)
          .eq('anio', anio);
    } catch (e) {
      debugPrint('📦 CuposAusenciaDS: ❌ Error al eliminar cupo: $e');
      rethrow;
    }
  }

  @override
  Future<int> diasLaborables(DateTime desde, DateTime hasta) async {
    try {
      final dynamic dias = await _supabase.rpc<dynamic>(
        'fn_dias_laborables',
        params: <String, dynamic>{'p_desde': _fecha(desde), 'p_hasta': _fecha(hasta)},
      );
      return (dias as num?)?.toInt() ?? 0;
    } catch (e) {
      debugPrint('📦 CuposAusenciaDS: ❌ Error al contar días laborables: $e');
      rethrow;
    }
  }
}
