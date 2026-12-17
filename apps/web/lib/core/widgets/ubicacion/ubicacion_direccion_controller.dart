import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/services/geocoding_service.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';

/// Guarda el punto: el formulario decide si es de paciente o de centro
typedef GuardarUbicacion = Future<void> Function(UbicacionDireccionEntity? ubicacion);

/// Estado del punto de una dirección en un formulario (minimapa).
///
/// El punto se guarda **después** de guardar la ficha ([persistir]): si se
/// guardara antes y la ficha cambiara la dirección, la BD lo borraría.
class UbicacionDireccionController extends ChangeNotifier {
  UbicacionDireccionController({GeocodingService? geocoding}) : _geocoding = geocoding;

  GeocodingService? _geocoding;
  GeocodingService get _buscador => _geocoding ??= GetIt.instance<GeocodingService>();

  UbicacionDireccionEntity? _inicial;
  UbicacionDireccionEntity? _valor;
  bool _buscando = false;
  String? _error;
  bool _cerrado = false;

  UbicacionDireccionEntity? get valor => _valor;
  bool get buscando => _buscando;
  String? get error => _error;

  /// Hay cambios del usuario sin guardar
  bool get modificado => _valor != _inicial;

  /// Punto guardado de la ficha que se edita
  Future<void> cargar(Future<UbicacionDireccionEntity?> lectura) async {
    try {
      _inicial = _valor = await lectura;
    } catch (e) {
      debugPrint('📍 Ubicación: no se pudo leer el punto guardado: $e');
    }
    _avisar();
  }

  /// Busca la dirección y deja el punto como "sin revisar"
  Future<bool> buscar(String consulta, {String? contexto}) async {
    if (consulta.trim().isEmpty) {
      _error = 'Escribe primero la dirección';
      _avisar();
      return false;
    }
    _buscando = true;
    _error = null;
    _avisar();
    try {
      final GeocodingResult r = await _buscador.geocodificar(query: consulta, contexto: contexto);
      _valor = UbicacionDireccionEntity(latitud: r.latitud, longitud: r.longitud, fuente: FuenteUbicacion.auto);
      return true;
    } catch (e) {
      debugPrint('📍 Ubicación: búsqueda sin resultado: $e');
      _error = 'No se ha encontrado la dirección. Pulsa en el mapa para colocar la chincheta.';
      return false;
    } finally {
      _buscando = false;
      _avisar();
    }
  }

  /// Chincheta colocada a mano → revisada
  void colocar(double latitud, double longitud) {
    _valor = UbicacionDireccionEntity(latitud: latitud, longitud: longitud, fuente: FuenteUbicacion.manual);
    _error = null;
    _avisar();
  }

  /// "Dar por buena" la ubicación encontrada por el buscador
  void confirmar() {
    _valor = _valor?.copyWith(fuente: FuenteUbicacion.manual);
    _avisar();
  }

  void quitar() {
    _valor = null;
    _avisar();
  }

  /// Tras guardar la ficha. No lanza errores (se ejecuta con el diálogo ya cerrado).
  ///
  /// - Con cambios del usuario: se guarda su punto.
  /// - Sin punto, o si cambió la dirección: se busca y se guarda como "sin revisar".
  Future<void> persistir({
    required GuardarUbicacion guardar,
    required bool direccionCambiada,
    required String consulta,
    String? contexto,
  }) async {
    final UbicacionDireccionEntity? valor = _valor;
    try {
      if (modificado) {
        await guardar(valor);
      } else if ((valor == null || direccionCambiada) && consulta.trim().isNotEmpty) {
        final GeocodingResult r = await _buscador.geocodificar(query: consulta, contexto: contexto);
        await guardar(UbicacionDireccionEntity(latitud: r.latitud, longitud: r.longitud, fuente: FuenteUbicacion.auto));
      }
    } catch (e) {
      debugPrint('📍 Ubicación: no se pudo guardar el punto: $e');
    }
  }

  void _avisar() {
    if (!_cerrado) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _cerrado = true;
    super.dispose();
  }
}
