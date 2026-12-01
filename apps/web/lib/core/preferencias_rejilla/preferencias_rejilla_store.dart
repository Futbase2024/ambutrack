import 'dart:async';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/preferencias_rejilla/preferencias_rejilla_repository.dart';
import 'package:flutter/foundation.dart';

/// Caché en memoria de las preferencias de rejilla del usuario.
///
/// - La primera vez que se abre una pantalla se lee de Supabase; después,
///   de memoria (al volver a la pantalla la rejilla sale ya configurada).
/// - Los cambios se guardan con un pequeño retardo (p. ej. al arrastrar el
///   ancho de una columna solo se escribe al terminar).
/// - Sin repositorio registrado (tests) funciona solo en memoria.
class PreferenciasRejillaStore {
  PreferenciasRejillaStore._();

  static final PreferenciasRejillaStore instance = PreferenciasRejillaStore._();

  static const Duration _retardo = Duration(milliseconds: 600);

  final Map<String, Map<String, dynamic>> _cache = <String, Map<String, dynamic>>{};
  final Map<String, Future<Map<String, dynamic>?>> _cargando = <String, Future<Map<String, dynamic>?>>{};
  final Map<String, Timer> _pendientes = <String, Timer>{};

  PreferenciasRejillaRepository? get _repo =>
      getIt.isRegistered<PreferenciasRejillaRepository>() ? getIt<PreferenciasRejillaRepository>() : null;

  /// Configuración en memoria (sin ir a la base de datos)
  Map<String, dynamic>? cached(String gridKey) => _cache[gridKey];

  /// Configuración guardada de [gridKey] (null si no hay)
  Future<Map<String, dynamic>?> load(String gridKey) {
    if (_cache.containsKey(gridKey)) {
      return Future<Map<String, dynamic>?>.value(_cache[gridKey]);
    }
    return _cargando.putIfAbsent(gridKey, () => _fetch(gridKey));
  }

  Future<Map<String, dynamic>?> _fetch(String gridKey) async {
    try {
      final PreferenciaRejillaEntity? pref = await _repo?.get(gridKey);
      if (pref != null) {
        _cache[gridKey] = pref.config;
      }
      return pref?.config;
    } catch (e) {
      debugPrint('⚠️ PreferenciasRejilla: no se pudieron cargar "$gridKey": $e');
      return null;
    } finally {
      unawaited(_cargando.remove(gridKey));
    }
  }

  /// Guarda la configuración (con retardo; las llamadas seguidas se agrupan)
  void save(String gridKey, Map<String, dynamic> config) {
    _cache[gridKey] = config;
    _pendientes.remove(gridKey)?.cancel();
    _pendientes[gridKey] = Timer(_retardo, () => _write(gridKey));
  }

  Future<void> _write(String gridKey) async {
    _pendientes.remove(gridKey);
    final Map<String, dynamic>? config = _cache[gridKey];
    final PreferenciasRejillaRepository? repo = _repo;
    if (config == null || repo == null) {
      return;
    }
    try {
      await repo.save(PreferenciaRejillaEntity(gridKey: gridKey, config: config));
    } catch (e) {
      debugPrint('⚠️ PreferenciasRejilla: no se pudieron guardar "$gridKey": $e');
    }
  }

  /// Vacía la caché (al cerrar sesión: las preferencias son por usuario)
  void clear() {
    for (final Timer t in _pendientes.values) {
      t.cancel();
    }
    _pendientes.clear();
    _cache.clear();
  }
}
