import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../entities/importacion_cuadrante_entity.dart';
import '../../importacion_cuadrante_contract.dart';
import '../../models/importacion_cuadrante_supabase_model.dart';

/// Implementación Supabase de la importación del cuadrante
class SupabaseImportacionCuadranteDataSource implements ImportacionCuadranteDataSource {
  SupabaseImportacionCuadranteDataSource({SupabaseClient? supabase})
      : _supabase = supabase ?? Supabase.instance.client;

  final SupabaseClient _supabase;

  static const int _pagina = 1000;

  Future<T> _ejecutar<T>(String operacion, Future<T> Function() accion) async {
    try {
      debugPrint('📥 ImportacionCuadranteDataSource: $operacion');
      return await accion();
    } on PostgrestException catch (e) {
      debugPrint('❌ ImportacionCuadranteDataSource.$operacion: ${e.message}');
      throw ImportacionCuadranteException(e.message);
    }
  }

  List<Map<String, dynamic>> _filas(Object? res) =>
      res is List ? res.whereType<Map<String, dynamic>>().toList() : const <Map<String, dynamic>>[];

  @override
  Future<DatosImportacionCuadrante> getDatosReferencia() {
    return _ejecutar('getDatosReferencia', () async {
      final List<Object?> res = await Future.wait<Object?>(<Future<Object?>>[
        _supabase
            .from('plantillas_turnos')
            .select(CodigoCuadranteSupabaseModel.selectPlantilla)
            .eq('activo', true)
            .not('codigo', 'is', null),
        _supabase
            .from('tipos_ausencia')
            .select(CodigoCuadranteSupabaseModel.selectAusencia)
            .eq('activo', true)
            .not('codigo', 'is', null),
        _supabase.from('personal_alias_importacion').select('alias_normalizado, id_personal'),
        _supabase.from('tpersonal').select(PersonaImportableSupabaseModel.select).order('nombre'),
        _supabase
            .from('tvehiculos')
            .select(VehiculoImportableSupabaseModel.select)
            .eq('activo', true)
            .order('matricula'),
      ]);
      return DatosImportacionCuadrante(
        codigosTurno: _filas(res[0]).map((Map<String, dynamic> j) => CodigoCuadranteSupabaseModel(j).toEntity()).toList(),
        codigosAusencia:
            _filas(res[1]).map((Map<String, dynamic> j) => CodigoCuadranteSupabaseModel(j).toEntity()).toList(),
        alias: <String, String>{
          for (final Map<String, dynamic> j in _filas(res[2]))
            j['alias_normalizado'].toString(): j['id_personal'].toString(),
        },
        personal: _filas(res[3]).map((Map<String, dynamic> j) => PersonaImportableSupabaseModel(j).toEntity()).toList(),
        vehiculos:
            _filas(res[4]).map((Map<String, dynamic> j) => VehiculoImportableSupabaseModel(j).toEntity()).toList(),
      );
    });
  }

  @override
  Future<LecturaImagenCuadranteEntity> leerImagenes(List<ImagenCuadrante> imagenes) async {
    try {
      debugPrint('📷 ImportacionCuadranteDataSource: leyendo ${imagenes.length} imagen(es) con IA');
      final FunctionResponse res = await _supabase.functions.invoke(
        'leer-cuadrante-imagen',
        body: <String, dynamic>{
          'imagenes': <Map<String, dynamic>>[
            for (final ImagenCuadrante img in imagenes)
              <String, dynamic>{'media_type': img.mediaType, 'data': base64Encode(img.bytes)},
          ],
        },
      );
      final Object? data = res.data;
      if (data is! Map<String, dynamic>) {
        throw const ImportacionCuadranteException('Respuesta inesperada al leer la imagen');
      }
      return LecturaImagenCuadranteModel(data).toEntity();
    } on FunctionException catch (e) {
      final Object? details = e.details;
      final String mensaje = switch (e.status) {
        _ when details is Map && details['error'] is String => details['error'] as String,
        // Sin respuesta (0) o función inexistente (404): el servicio no está desplegado o no hay red
        0 || 404 => 'El servicio de lectura de fotos no está disponible. '
            'Comprueba la conexión o avisa al administrador (función leer-cuadrante-imagen).',
        _ => 'No se pudo leer la imagen (${e.status})',
      };
      debugPrint('❌ ImportacionCuadranteDataSource.leerImagenes: $mensaje');
      throw ImportacionCuadranteException(mensaje);
    }
  }

  @override
  Future<Map<String, int>> contarTurnosMes({required int anio, required int mes, required List<String> personalIds}) {
    if (personalIds.isEmpty) {
      return Future<Map<String, int>>.value(const <String, int>{});
    }
    return _ejecutar('contarTurnosMes', () async {
      final String desde = DateTime(anio, mes).toUtc().toIso8601String();
      final String hasta = DateTime(anio, mes + 1).toUtc().toIso8601String();
      final Map<String, int> cuenta = <String, int>{};
      for (int inicio = 0;; inicio += _pagina) {
        final List<Map<String, dynamic>> filas = _filas(
          await _supabase
              .from('turnos')
              .select('idPersonal')
              .eq('activo', true)
              .eq('origen', 'cuadrante')
              .inFilter('idPersonal', personalIds)
              .gte('fechaInicio', desde)
              .lt('fechaInicio', hasta)
              .order('id')
              .range(inicio, inicio + _pagina - 1),
        );
        for (final Map<String, dynamic> f in filas) {
          final String id = f['idPersonal'].toString();
          cuenta[id] = (cuenta[id] ?? 0) + 1;
        }
        if (filas.length < _pagina) {
          return cuenta;
        }
      }
    });
  }

  @override
  Future<List<TurnoVehiculoEntity>> getTurnosConVehiculo({
    required List<String> personalIds,
    required DateTime desde,
    required DateTime hasta,
  }) {
    return _ejecutar('getTurnosConVehiculo', () async {
      if (personalIds.isEmpty) {
        return const <TurnoVehiculoEntity>[];
      }
      final List<TurnoVehiculoEntity> turnos = <TurnoVehiculoEntity>[];
      for (int inicio = 0;; inicio += _pagina) {
        final List<Map<String, dynamic>> filas = _filas(
          await _supabase
              .from('turnos')
              .select(TurnoVehiculoSupabaseModel.select)
              .eq('activo', true)
              .not('idVehiculo', 'is', null)
              .inFilter('idPersonal', personalIds)
              .gte('fechaInicio', desde.toUtc().toIso8601String())
              .lt('fechaInicio', hasta.toUtc().toIso8601String())
              .order('id')
              .range(inicio, inicio + _pagina - 1),
        );
        turnos.addAll(filas.map((Map<String, dynamic> j) => TurnoVehiculoSupabaseModel(j).toEntity()));
        if (filas.length < _pagina) {
          return turnos;
        }
      }
    });
  }

  @override
  Future<ResultadoImportacionCuadrante> importar(SolicitudImportacionCuadrante solicitud) {
    return _ejecutar('importar ${solicitud.mes}/${solicitud.anio}', () async {
      final dynamic res = await _supabase.rpc<dynamic>('fn_importar_cuadrante', params: solicitud.toRpcParams());
      if (res is! Map<String, dynamic>) {
        throw const ImportacionCuadranteException('Respuesta inesperada al importar el cuadrante');
      }
      return ResultadoImportacionCuadranteSupabaseModel(res).toEntity();
    });
  }

  @override
  Future<List<ImportacionCuadranteEntity>> getHistorial({int limite = 50}) {
    return _ejecutar('getHistorial', () async {
      final List<Map<String, dynamic>> filas = _filas(
        await _supabase
            .from('importaciones_cuadrante')
            .select(ImportacionCuadranteSupabaseModel.select)
            .order('secuencia', ascending: false)
            .limit(limite),
      );
      return filas.map((Map<String, dynamic> j) => ImportacionCuadranteSupabaseModel.fromJson(j).toEntity()).toList();
    });
  }

  @override
  Future<void> deshacer(String importacionId) {
    return _ejecutar('deshacer $importacionId', () async {
      await _supabase.rpc<dynamic>(
        'fn_deshacer_importacion_cuadrante',
        params: <String, dynamic>{'p_importacion_id': importacionId},
      );
    });
  }

  @override
  Future<void> eliminar(String importacionId) {
    return _ejecutar('eliminar $importacionId', () async {
      await _supabase.rpc<dynamic>(
        'fn_eliminar_importacion_cuadrante',
        params: <String, dynamic>{'p_importacion_id': importacionId},
      );
    });
  }
}
