import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../entities/its_estado_vehiculo_entity.dart';
import '../../entities/vehiculo_its_entity.dart';
import '../../models/vehiculo_its_supabase_models.dart';
import '../../vehiculo_its_contract.dart';

/// Implementación Supabase del módulo ITS
class SupabaseVehiculoItsDataSource implements VehiculoItsDataSource {
  SupabaseVehiculoItsDataSource({SupabaseClient? supabase}) : _supabase = supabase ?? Supabase.instance.client;

  final SupabaseClient _supabase;

  static const String _tabla = 'vehiculo_its';
  static const String _vista = 'v_its_estado_vehiculo';
  static const String _bucket = 'documentos';

  /// Orden de urgencia: lo que bloquea primero, luego lo que vence antes
  static const List<ItsEstado> _orden = <ItsEstado>[
    ItsEstado.desfavorable,
    ItsEstado.caducada,
    ItsEstado.critica,
    ItsEstado.proxima,
    ItsEstado.sinIts,
    ItsEstado.vigente,
  ];

  static String _dia(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<T> _ejecutar<T>(String operacion, Future<T> Function() accion) async {
    try {
      debugPrint('🚑 VehiculoItsDataSource: $operacion');
      return await accion();
    } on PostgrestException catch (e) {
      debugPrint('❌ VehiculoItsDataSource.$operacion: ${e.message}');
      throw VehiculoItsException(e.message);
    } on StorageException catch (e) {
      debugPrint('❌ VehiculoItsDataSource.$operacion (storage): ${e.message}');
      throw VehiculoItsException('No se pudo procesar el certificado: ${e.message}');
    }
  }

  @override
  Future<List<ItsEstadoVehiculoEntity>> getEstadoFlota() {
    return _ejecutar('getEstadoFlota', () async {
      final List<Map<String, dynamic>> filas = await _supabase.from(_vista).select().order('matricula');
      final List<ItsEstadoVehiculoEntity> lista = filas
          .map((Map<String, dynamic> j) => ItsEstadoVehiculoSupabaseModel.fromJson(j).toEntity())
          .toList();
      lista.sort((ItsEstadoVehiculoEntity a, ItsEstadoVehiculoEntity b) {
        final int porEstado = _orden.indexOf(a.estado).compareTo(_orden.indexOf(b.estado));
        if (porEstado != 0) {
          return porEstado;
        }
        return (a.diasRestantes ?? 1 << 20).compareTo(b.diasRestantes ?? 1 << 20);
      });
      return lista;
    });
  }

  @override
  Future<ItsEstadoVehiculoEntity?> getEstadoVehiculo(String vehiculoId) {
    return _ejecutar('getEstadoVehiculo', () async {
      final Map<String, dynamic>? fila =
          await _supabase.from(_vista).select().eq('vehiculo_id', vehiculoId).maybeSingle();
      return fila == null ? null : ItsEstadoVehiculoSupabaseModel.fromJson(fila).toEntity();
    });
  }

  @override
  Future<List<VehiculoItsEntity>> getByVehiculo(String vehiculoId) {
    return _ejecutar('getByVehiculo', () async {
      final List<Map<String, dynamic>> filas = await _supabase
          .from(_tabla)
          .select()
          .eq('vehiculo_id', vehiculoId)
          .order('fecha_inspeccion', ascending: false)
          .order('created_at', ascending: false);
      return filas.map((Map<String, dynamic> j) => VehiculoItsSupabaseModel.fromJson(j).toEntity()).toList();
    });
  }

  @override
  Future<VehiculoItsEntity> create(VehiculoItsEntity its) {
    return _ejecutar('create', () async {
      final Map<String, dynamic> fila =
          await _supabase.from(_tabla).insert(VehiculoItsSupabaseModel.toJson(its)).select().single();
      return VehiculoItsSupabaseModel.fromJson(fila).toEntity();
    });
  }

  @override
  Future<VehiculoItsEntity> update(VehiculoItsEntity its) {
    return _ejecutar('update', () async {
      final Map<String, dynamic> fila = await _supabase
          .from(_tabla)
          .update(VehiculoItsSupabaseModel.toJson(its))
          .eq('id', its.id)
          .select()
          .single();
      return VehiculoItsSupabaseModel.fromJson(fila).toEntity();
    });
  }

  @override
  Future<void> delete(String id) {
    return _ejecutar('delete', () async {
      final List<Map<String, dynamic>> borradas = await _supabase.from(_tabla).delete().eq('id', id).select('id');
      if (borradas.isEmpty) {
        throw const VehiculoItsException('No tienes permiso para eliminar esta ITS');
      }
    });
  }

  @override
  Future<void> actualizarIntervalo({required String vehiculoId, required int meses}) {
    return _ejecutar('actualizarIntervalo', () async {
      if (meses < 1 || meses > 120) {
        throw const VehiculoItsException('El intervalo debe estar entre 1 y 120 meses');
      }
      await _supabase.from('tvehiculos').update(<String, dynamic>{'its_intervalo_meses': meses}).eq('id', vehiculoId);
    });
  }

  @override
  Future<String> subirDocumento({
    required String vehiculoId,
    required Uint8List bytes,
    required String nombreFichero,
  }) {
    return _ejecutar('subirDocumento', () async {
      final Object? empresa = await _supabase.rpc<dynamic>('fn_mi_empresa_id');
      if (empresa == null) {
        throw const VehiculoItsException('No se pudo determinar la empresa del usuario');
      }
      final String limpio = nombreFichero.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
      final String path = 'its/$empresa/$vehiculoId/${DateTime.now().millisecondsSinceEpoch}_$limpio';
      await _supabase.storage
          .from(_bucket)
          .uploadBinary(path, bytes, fileOptions: FileOptions(contentType: _contentType(limpio)));
      return path;
    });
  }

  static String _contentType(String nombre) {
    final String n = nombre.toLowerCase();
    if (n.endsWith('.pdf')) {
      return 'application/pdf';
    }
    if (n.endsWith('.png')) {
      return 'image/png';
    }
    return 'image/jpeg';
  }

  @override
  Future<String> urlDocumento(String path, {int segundos = 600}) {
    return _ejecutar('urlDocumento', () => _supabase.storage.from(_bucket).createSignedUrl(path, segundos));
  }

  @override
  Future<bool> estaBloqueado(String vehiculoId, {DateTime? fecha}) {
    return _ejecutar('estaBloqueado', () async {
      final Object? r = await _supabase.rpc<dynamic>(
        'fn_vehiculo_its_bloqueado',
        params: <String, dynamic>{'p_vehiculo': vehiculoId, 'p_fecha': fecha == null ? null : _dia(fecha)},
      );
      return r == true;
    });
  }
}
