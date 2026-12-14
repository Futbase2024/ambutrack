import 'package:ambutrack_web/features/cuadrante/importacion/domain/cuadrante_excel_parser.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/domain/importacion_entities.dart';

/// Convierte el código de una celda en turno, ausencia, libre o desconocido.
///
/// Los códigos vienen de `plantillas_turnos.codigo` y `tipos_ausencia.codigo`.
/// Reglas extra de la hoja:
/// - `APx` (AP1, AP2…) = el tipo con código `AP`.
/// - `2026`, `2027`… = vacaciones (código `V`) descontadas del cupo de ese año.
class TraductorCodigos {
  TraductorCodigos({
    required Map<String, String> plantillasPorCodigo,
    required Map<String, String> ausenciasPorCodigo,
    Map<String, CeldaTraducida> asignacionesManuales = const <String, CeldaTraducida>{},
  }) : _plantillas = _normalizarClaves(plantillasPorCodigo),
       _ausencias = _normalizarClaves(ausenciasPorCodigo),
       _manuales = asignacionesManuales.map(
         (String k, CeldaTraducida v) => MapEntry<String, CeldaTraducida>(CuadranteExcelParser.normalizarCodigo(k), v),
       );

  static const String codigoVacaciones = 'V';
  static const String codigoAsuntosPropios = 'AP';

  final Map<String, String> _plantillas;
  final Map<String, String> _ausencias;
  final Map<String, CeldaTraducida> _manuales;

  static final RegExp _anio = RegExp(r'^20\d{2}$');

  /// Devuelve una copia con [codigo] asignado a mano (para códigos desconocidos)
  TraductorCodigos conAsignacion(String codigo, CeldaTraducida destino) {
    return TraductorCodigos(
      plantillasPorCodigo: _plantillas,
      ausenciasPorCodigo: _ausencias,
      asignacionesManuales: <String, CeldaTraducida>{..._manuales, codigo: destino},
    );
  }

  CeldaTraducida traducir(String codigoCelda) {
    final String codigo = CuadranteExcelParser.normalizarCodigo(codigoCelda);
    if (codigo.isEmpty) {
      return const CeldaLibre();
    }
    final CeldaTraducida? manual = _manuales[codigo];
    if (manual != null) {
      return manual;
    }
    final String? plantilla = _plantillas[codigo];
    if (plantilla != null) {
      return CeldaTurno(plantillaId: plantilla, codigo: codigo);
    }
    final String? ausencia = _ausencias[codigo];
    if (ausencia != null) {
      return CeldaAusencia(tipoAusenciaId: ausencia, codigo: codigo);
    }
    return _reglasEspeciales(codigo);
  }

  CeldaTraducida _reglasEspeciales(String codigo) {
    final String? asuntos = _ausencias[codigoAsuntosPropios];
    if (asuntos != null && codigo.startsWith(codigoAsuntosPropios)) {
      return CeldaAusencia(tipoAusenciaId: asuntos, codigo: codigoAsuntosPropios);
    }
    final String? vacaciones = _ausencias[codigoVacaciones];
    if (vacaciones != null && _anio.hasMatch(codigo)) {
      return CeldaAusencia(tipoAusenciaId: vacaciones, codigo: codigoVacaciones, anioImputacion: int.parse(codigo));
    }
    return CeldaDesconocida(codigo);
  }

  static Map<String, String> _normalizarClaves(Map<String, String> mapa) {
    return mapa.map((String k, String v) => MapEntry<String, String>(CuadranteExcelParser.normalizarCodigo(k), v));
  }
}
