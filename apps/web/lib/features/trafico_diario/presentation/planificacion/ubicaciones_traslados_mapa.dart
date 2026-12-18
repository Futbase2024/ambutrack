import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/services/geocoding_service.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/domicilios_guardados.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_mapa_partes.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_traslado_valores.dart';
import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

/// Dónde está cada extremo (origen/destino) de los traslados del mapa.
///
/// Primero lo guardado en BD (coordenadas del centro o del domicilio del paciente);
/// si no hay, lo busca por texto (Nominatim, 1 por segundo) y lo guarda en memoria.
class UbicacionesTrasladosMapa {
  UbicacionesTrasladosMapa({required this.valores, required this.centros});

  /// Coordenadas por texto de lugar (null = no encontrado). Se conserva entre días y vistas.
  static final Map<String, LatLng?> _cache = <String, LatLng?>{};

  final GeocodingService _geo = getIt<GeocodingService>();
  final DomiciliosGuardados _domicilios = DomiciliosGuardados();
  int _version = 0;

  PlanificarTrasladoValores valores;

  /// Coordenadas guardadas de los centros (por id o nombre)
  Map<String, LatLng> centros;

  /// Deja de buscar (cambio de traslados o mapa cerrado)
  void cancelar() => _version++;

  String lugar(TrasladoEntity t, {required bool origen}) => lugarTrasladoMapa(valores, t, origen: origen);

  /// Coordenadas guardadas del centro de ese extremo (null si es domicilio o no tiene)
  LatLng? _centro(TrasladoEntity t, {required bool origen}) {
    if ((origen ? t.tipoOrigen : t.tipoDestino) != 'centro_hospitalario') {
      return null;
    }
    final String valor = ((origen ? t.origen : t.destino) ?? '').trim();
    return centros[valor] ?? centros[valor.toUpperCase()];
  }

  /// Punto guardado en BD: el del centro o el del domicilio del paciente
  LatLng? _guardado(TrasladoEntity t, {required bool origen}) =>
      _centro(t, origen: origen) ?? _domicilios.de(t, origen: origen);

  /// Posición de un extremo: la guardada; si no hay, la encontrada por el buscador
  LatLng? punto(TrasladoEntity t, {required bool origen}) =>
      _guardado(t, origen: origen) ?? _cache[lugar(t, origen: origen)];

  /// Ya se sabe que el origen no se encuentra (los centros con coordenadas no se buscan)
  bool sinUbicar(TrasladoEntity t) {
    if (_guardado(t, origen: true) != null) {
      return false;
    }
    final String l = lugar(t, origen: true);
    return _cache.containsKey(l) && _cache[l] == null;
  }

  /// Carga los domicilios guardados y busca los lugares que faltan, uno a uno.
  ///
  /// [onCambio] se llama cada vez que hay posiciones nuevas (reencuadrar = carga completa);
  /// [vivo] corta la búsqueda si el mapa ya no está.
  Future<void> ubicar(
    List<TrasladoEntity> traslados, {
    required void Function({required bool reencuadrar}) onCambio,
    required bool Function() vivo,
  }) async {
    final int version = ++_version;
    bool sigue() => vivo() && version == _version;
    if (await _domicilios.cargar(traslados)) {
      if (!sigue()) {
        return;
      }
      onCambio(reencuadrar: true);
    }
    final List<String> pendientes = <String>{
      for (final TrasladoEntity t in traslados.where(FiltroMapa.todos.incluye)) ...<String>[
        if (_guardado(t, origen: true) == null) lugar(t, origen: true),
        if (_guardado(t, origen: false) == null) lugar(t, origen: false),
      ],
    }.where((String l) => l.trim().isNotEmpty && !_cache.containsKey(l)).toList();
    for (final String l in pendientes) {
      if (!sigue()) {
        return;
      }
      final Stopwatch reloj = Stopwatch()..start();
      try {
        final Map<String, double> c = await _geo.obtenerCoordenadas(query: l);
        _cache[l] = LatLng(c['lat']!, c['lng']!);
      } catch (e) {
        debugPrint('📍 UbicacionesTrasladosMapa: sin ubicar "$l": $e');
        _cache[l] = null;
      }
      if (!sigue()) {
        return;
      }
      onCambio(reencuadrar: false);
      // Respeta el límite de Nominatim (1 petición por segundo) si la respuesta no vino de caché
      if (reloj.elapsedMilliseconds > 60) {
        await Future<void>.delayed(const Duration(milliseconds: 1100));
      }
    }
    if (sigue()) {
      onCambio(reencuadrar: true);
    }
  }
}
