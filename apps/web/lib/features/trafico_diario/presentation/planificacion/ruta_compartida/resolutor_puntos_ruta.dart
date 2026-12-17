import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/services/geocoding_service.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/ruta_compartida_modelos.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';

/// Texto que se busca para un extremo del traslado ("C/ REAL 1, VEJER")
typedef LugarTexto = String Function(TrasladoEntity traslado, {required bool origen});

/// Traslado con sus dos puntos ya ubicados
class PuntosTraslado {
  const PuntosTraslado({required this.traslado, required this.recogida, required this.destino});

  final TrasladoEntity traslado;
  final PuntoRuta recogida;
  final PuntoRuta destino;
}

/// Puntos encontrados y avisos de los que no se pudieron ubicar
class PuntosResueltos {
  const PuntosResueltos(this.puntos, this.avisos);

  final List<PuntosTraslado> puntos;
  final List<String> avisos;
}

/// Ubica la recogida y el destino de cada traslado:
/// 1. punto guardado (domicilio del paciente o centro);
/// 2. si falta, se busca la dirección y se **guarda** como "sin revisar", para
///    no volver a buscarla (ver docs/plans/ruta_compartida_conductor.md, F2).
class ResolutorPuntosRuta {
  ResolutorPuntosRuta({
    required this.lugar,
    GeocodingService? geocoding,
    UbicacionesDireccionDataSource? ubicaciones,
    CentroHospitalarioDataSource? centros,
  }) : _geocoding = geocoding,
       _ubicacionesDs = ubicaciones,
       _centrosDs = centros;

  final LugarTexto lugar;

  // Se crean al usarse (en tests sin Supabase no se llegan a crear)
  GeocodingService? _geocoding;
  UbicacionesDireccionDataSource? _ubicacionesDs;
  CentroHospitalarioDataSource? _centrosDs;

  static const String _domicilio = 'domicilio_paciente';
  static const String _centro = 'centro_hospitalario';

  /// Nominatim admite 1 búsqueda por segundo
  static const Duration _pausaBuscador = Duration(milliseconds: 1100);

  final Map<String, PuntoRuta?> _pacientes = <String, PuntoRuta?>{};
  Map<String, CentroHospitalarioEntity>? _centros;
  final Map<String, PuntoRuta?> _puntosCentro = <String, PuntoRuta?>{};
  DateTime? _ultimaBusqueda;

  GeocodingService get _buscador => _geocoding ??= GetIt.instance<GeocodingService>();
  UbicacionesDireccionDataSource get _ubicaciones =>
      _ubicacionesDs ??= UbicacionesDireccionDataSourceFactory.createSupabase();
  CentroHospitalarioDataSource get _centrosRepo => _centrosDs ??= CentroHospitalarioDataSourceFactory.createSupabase();

  Future<PuntosResueltos> resolver(List<TrasladoEntity> traslados, {required String Function(TrasladoEntity) nombre}) async {
    final List<PuntosTraslado> puntos = <PuntosTraslado>[];
    final List<String> avisos = <String>[];
    for (final TrasladoEntity t in traslados) {
      final PuntoRuta? a = await _punto(t, origen: true);
      final PuntoRuta? b = await _punto(t, origen: false);
      if (a == null || b == null) {
        final String donde = a == null ? lugar(t, origen: true) : lugar(t, origen: false);
        avisos.add('No se ha podido ubicar "$donde" (${nombre(t)}): se deja fuera de la ruta');
        continue;
      }
      puntos.add(PuntosTraslado(traslado: t, recogida: a, destino: b));
    }
    return PuntosResueltos(puntos, avisos);
  }

  Future<PuntoRuta?> _punto(TrasladoEntity t, {required bool origen}) async {
    final String tipo = (origen ? t.tipoOrigen : t.tipoDestino) ?? '';
    final String texto = lugar(t, origen: origen);
    if (tipo == _domicilio && t.idPaciente != null) {
      return _domicilioPaciente(t.idPaciente!, texto);
    }
    if (tipo == _centro) {
      return _puntoCentro(((origen ? t.origen : t.destino) ?? '').trim().toUpperCase(), texto);
    }
    return _buscar(texto);
  }

  Future<PuntoRuta?> _domicilioPaciente(String id, String texto) async {
    if (_pacientes.containsKey(id)) {
      return _pacientes[id];
    }
    UbicacionDireccionEntity? u;
    try {
      u = await _ubicaciones.getPaciente(id);
    } catch (e) {
      debugPrint('🧭 Ruta: no se pudo leer el punto del paciente $id: $e');
    }
    PuntoRuta? p = u == null ? null : PuntoRuta(latitud: u.latitud, longitud: u.longitud, nombre: texto);
    if (p == null) {
      p = await _buscar(texto);
      if (p != null) {
        await _guardar(() => _ubicaciones.guardarPaciente(id, _auto(p!)));
      }
    }
    return _pacientes[id] = p;
  }

  Future<PuntoRuta?> _puntoCentro(String nombreCentro, String texto) async {
    if (_puntosCentro.containsKey(nombreCentro)) {
      return _puntosCentro[nombreCentro];
    }
    final CentroHospitalarioEntity? c = (await _cargarCentros())[nombreCentro];
    final List<double>? xy = leerPunto(c?.coordenadasGps);
    PuntoRuta? p = xy == null ? null : PuntoRuta(latitud: xy[1], longitud: xy[0], nombre: texto);
    if (p == null) {
      p = await _buscar(texto);
      if (p != null && c != null) {
        await _guardar(() => _ubicaciones.guardarCentro(c.id, _auto(p!)));
      }
    }
    return _puntosCentro[nombreCentro] = p;
  }

  Future<Map<String, CentroHospitalarioEntity>> _cargarCentros() async {
    if (_centros != null) {
      return _centros!;
    }
    try {
      final List<CentroHospitalarioEntity> todos = await _centrosRepo.getAll();
      _centros = <String, CentroHospitalarioEntity>{
        for (final CentroHospitalarioEntity c in todos) c.nombre.trim().toUpperCase(): c,
      };
    } catch (e) {
      debugPrint('🧭 Ruta: no se pudieron cargar los centros: $e');
      _centros = <String, CentroHospitalarioEntity>{};
    }
    return _centros!;
  }

  Future<PuntoRuta?> _buscar(String texto) async {
    if (texto.trim().isEmpty) {
      return null;
    }
    final DateTime? ultima = _ultimaBusqueda;
    if (ultima != null) {
      final Duration espera = _pausaBuscador - DateTime.now().difference(ultima);
      if (espera > Duration.zero) {
        await Future<void>.delayed(espera);
      }
    }
    _ultimaBusqueda = DateTime.now();
    try {
      final GeocodingResult r = await _buscador.geocodificar(query: texto);
      return PuntoRuta(latitud: r.latitud, longitud: r.longitud, nombre: texto);
    } catch (e) {
      debugPrint('🧭 Ruta: "$texto" sin ubicar: $e');
      return null;
    }
  }

  static UbicacionDireccionEntity _auto(PuntoRuta p) =>
      UbicacionDireccionEntity(latitud: p.latitud, longitud: p.longitud, fuente: FuenteUbicacion.auto);

  /// Guardar el punto encontrado no debe impedir calcular la ruta
  static Future<void> _guardar(Future<void> Function() accion) async {
    try {
      await accion();
    } catch (e) {
      debugPrint('🧭 Ruta: no se pudo guardar el punto encontrado: $e');
    }
  }

  /// `point` de Postgres "(lng,lat)" → [lng, lat]
  static List<double>? leerPunto(String? texto) {
    if (texto == null) {
      return null;
    }
    final List<String> partes = texto.replaceAll(RegExp(r'[()\s]'), '').split(',');
    if (partes.length != 2) {
      return null;
    }
    final double? x = double.tryParse(partes[0]);
    final double? y = double.tryParse(partes[1]);
    return x == null || y == null ? null : <double>[x, y];
  }
}
