import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../entities/ubicacion_direccion_entity.dart';
import '../../models/ubicacion_direccion_supabase_model.dart';
import '../../ubicaciones_direccion_contract.dart';

/// Implementación Supabase de [UbicacionesDireccionDataSource]
class SupabaseUbicacionesDireccionDataSource implements UbicacionesDireccionDataSource {
  SupabaseUbicacionesDireccionDataSource({SupabaseClient? supabase})
      : _supabase = supabase ?? Supabase.instance.client;

  final SupabaseClient _supabase;

  static const String _pacientes = 'pacientes';
  static const String _centros = 'tcentros_hospitalarios';

  @override
  Future<UbicacionDireccionEntity?> getPaciente(String pacienteId) async {
    final Map<String, dynamic>? fila = await _supabase
        .from(_pacientes)
        .select(UbicacionDireccionSupabaseModel.columnasPaciente)
        .eq('id', pacienteId)
        .maybeSingle();
    return fila == null ? null : UbicacionDireccionSupabaseModel.desdePaciente(fila);
  }

  @override
  Future<Map<String, UbicacionDireccionEntity>> getPacientes(List<String> pacienteIds) async {
    if (pacienteIds.isEmpty) {
      return <String, UbicacionDireccionEntity>{};
    }
    final List<Map<String, dynamic>> filas = await _supabase
        .from(_pacientes)
        .select('id, ${UbicacionDireccionSupabaseModel.columnasPaciente}')
        .inFilter('id', pacienteIds.toSet().toList());
    final Map<String, UbicacionDireccionEntity> res = <String, UbicacionDireccionEntity>{};
    for (final Map<String, dynamic> f in filas) {
      final UbicacionDireccionEntity? u = UbicacionDireccionSupabaseModel.desdePaciente(f);
      if (u != null) {
        res[f['id'] as String] = u;
      }
    }
    return res;
  }

  @override
  Future<void> guardarPaciente(String pacienteId, UbicacionDireccionEntity? ubicacion) async {
    debugPrint('📍 Ubicaciones: paciente $pacienteId → ${ubicacion?.fuente.valor ?? 'sin punto'}');
    await _supabase
        .from(_pacientes)
        .update(UbicacionDireccionSupabaseModel.aPaciente(ubicacion))
        .eq('id', pacienteId);
  }

  @override
  Future<UbicacionDireccionEntity?> getCentro(String centroId) async {
    final Map<String, dynamic>? fila = await _supabase
        .from(_centros)
        .select(UbicacionDireccionSupabaseModel.columnasCentro)
        .eq('id', centroId)
        .maybeSingle();
    return fila == null ? null : UbicacionDireccionSupabaseModel.desdeCentro(fila);
  }

  @override
  Future<void> guardarCentro(String centroId, UbicacionDireccionEntity? ubicacion) async {
    debugPrint('📍 Ubicaciones: centro $centroId → ${ubicacion?.fuente.valor ?? 'sin punto'}');
    await _supabase.from(_centros).update(UbicacionDireccionSupabaseModel.aCentro(ubicacion)).eq('id', centroId);
  }
}
