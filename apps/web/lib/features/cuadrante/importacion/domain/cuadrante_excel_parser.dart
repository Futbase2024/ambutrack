import 'package:ambutrack_web/features/cuadrante/importacion/domain/importacion_entities.dart';
import 'package:excel/excel.dart';

/// Error de formato al leer el Excel del cuadrante (mensaje apto para el usuario)
class CuadranteFormatoException implements Exception {
  const CuadranteFormatoException(this.mensaje);

  final String mensaje;

  @override
  String toString() => mensaje;
}

/// Lee la pestaña del cuadrante mensual exportada de Google Sheets.
///
/// No depende de columnas fijas: localiza la fila con los días 1..N, la columna
/// de nombres (la de más texto a la izquierda del día 1) y el título "ENERO 2027".
class CuadranteExcelParser {
  const CuadranteExcelParser();

  static const String hojaPorDefecto = 'CUADRANTE';
  static const int _minDias = 28;

  static const List<String> _meses = <String>[
    'ENERO', 'FEBRERO', 'MARZO', 'ABRIL', 'MAYO', 'JUNIO', //
    'JULIO', 'AGOSTO', 'SEPTIEMBRE', 'OCTUBRE', 'NOVIEMBRE', 'DICIEMBRE',
  ];

  static const Set<String> _letrasSemana = <String>{'L', 'M', 'X', 'J', 'V', 'S', 'D'};

  /// Nombres de las pestañas del libro
  List<String> nombresHojas(List<int> bytes) => _abrir(bytes).tables.keys.toList();

  /// Lee la pestaña [hoja] (o CUADRANTE, o la primera)
  HojaCuadrante parse(List<int> bytes, {String? hoja}) {
    final Excel libro = _abrir(bytes);
    final String nombre = _elegirHoja(libro, hoja);
    final List<List<String>> celdas = _aTexto(libro.tables[nombre]!.rows);

    final _Cabecera cab = _buscarCabecera(celdas);
    final int colNombre = _buscarColumnaNombres(celdas, cab);
    final (int?, int?) mesAnio = _buscarTitulo(libro.tables[nombre]!.rows, celdas, cab.fila);

    return HojaCuadrante(
      nombreHoja: nombre,
      anio: mesAnio.$2,
      mes: mesAnio.$1,
      numeroDias: cab.numeroDias,
      filas: _leerFilas(celdas, cab, colNombre),
    );
  }

  static const CuadranteFormatoException _noEsExcel = CuadranteFormatoException(
    'El archivo no es un Excel válido (.xlsx). Descárgalo de Google Sheets como Excel.',
  );

  Excel _abrir(List<int> bytes) {
    // Un .xlsx es un ZIP: empieza por "PK"
    if (bytes.length < 4 || bytes[0] != 0x50 || bytes[1] != 0x4B) {
      throw _noEsExcel;
    }
    try {
      return Excel.decodeBytes(bytes);
    } on Object {
      // El paquete lanza UnsupportedError (no Exception) con ZIPs que no son .xlsx
      throw _noEsExcel;
    }
  }

  String _elegirHoja(Excel libro, String? hoja) {
    final List<String> nombres = libro.tables.keys.toList();
    if (nombres.isEmpty) {
      throw const CuadranteFormatoException('El Excel no tiene pestañas');
    }
    final String buscada = (hoja ?? hojaPorDefecto).trim().toUpperCase();
    return nombres.firstWhere(
      (String n) => n.trim().toUpperCase() == buscada,
      orElse: () {
        if (hoja != null) {
          throw CuadranteFormatoException('No existe la pestaña "$hoja"');
        }
        return nombres.first;
      },
    );
  }

  List<List<String>> _aTexto(List<List<Data?>> filas) {
    return filas.map((List<Data?> fila) => fila.map((Data? d) => textoCelda(d?.value)).toList()).toList();
  }

  /// Texto normalizado de una celda: sin espacios sobrantes, enteros sin ".0"
  static String textoCelda(CellValue? valor) {
    return switch (valor) {
      null => '',
      IntCellValue(:final int value) => value.toString(),
      DoubleCellValue(:final double value) =>
        value == value.roundToDouble() ? value.toInt().toString() : value.toString(),
      TextCellValue() => valor.value.toString().trim(),
      _ => valor.toString().trim(),
    };
  }

  _Cabecera _buscarCabecera(List<List<String>> celdas) {
    final _Cabecera? porNumeros = _buscarRacha(celdas, (int i, String t) => t == '${i + 1}');
    if (porNumeros != null) {
      return porNumeros;
    }
    // Plan B: fila de días de la semana (L M X J V S D) si los números son fórmulas
    final _Cabecera? porLetras = _buscarRacha(celdas, (int i, String t) => _letrasSemana.contains(t.toUpperCase()));
    if (porLetras != null) {
      return porLetras;
    }
    throw const CuadranteFormatoException(
      'No se encontró la fila con los días del mes (1, 2, 3…). ¿Es la pestaña del cuadrante?',
    );
  }

  /// Primera fila con al menos 28 celdas seguidas que cumplan [cumple] (i = posición en la racha)
  _Cabecera? _buscarRacha(List<List<String>> celdas, bool Function(int i, String texto) cumple) {
    for (int f = 0; f < celdas.length && f < 40; f++) {
      final List<String> fila = celdas[f];
      for (int c = 0; c < fila.length; c++) {
        int n = 0;
        while (c + n < fila.length && n < 31 && cumple(n, fila[c + n])) {
          n++;
        }
        if (n >= _minDias) {
          return _Cabecera(fila: f, colDia1: c, numeroDias: n);
        }
      }
    }
    return null;
  }

  int _buscarColumnaNombres(List<List<String>> celdas, _Cabecera cab) {
    final RegExp palabra = RegExp('[A-ZÁÉÍÓÚÑ]{2,}', caseSensitive: false);
    int mejorCol = -1;
    int mejorCuenta = 0;
    for (int c = 0; c < cab.colDia1; c++) {
      int cuenta = 0;
      for (int f = cab.fila + 1; f < celdas.length; f++) {
        if (c < celdas[f].length && palabra.hasMatch(celdas[f][c])) {
          cuenta++;
        }
      }
      if (cuenta > mejorCuenta) {
        mejorCuenta = cuenta;
        mejorCol = c;
      }
    }
    if (mejorCol < 0) {
      throw const CuadranteFormatoException('No se encontró la columna con los nombres de los trabajadores');
    }
    return mejorCol;
  }

  /// (mes, año) del título "ENERO 2027" o de una celda fecha encima de la cabecera
  (int?, int?) _buscarTitulo(List<List<Data?>> datos, List<List<String>> celdas, int filaCabecera) {
    final RegExp titulo = RegExp(r'^\s*([A-ZÁÉÍÓÚ]+)\s+(?:DE\s+)?(\d{4})\s*$', caseSensitive: false);
    for (int f = 0; f <= filaCabecera && f < celdas.length; f++) {
      for (int c = 0; c < celdas[f].length; c++) {
        final RegExpMatch? m = titulo.firstMatch(celdas[f][c]);
        final int mes = m == null ? -1 : _meses.indexOf(m.group(1)!.toUpperCase());
        if (m != null && mes >= 0) {
          return (mes + 1, int.parse(m.group(2)!));
        }
        final CellValue? v = datos[f][c]?.value;
        if (v is DateCellValue) {
          return (v.month, v.year);
        }
        if (v is DateTimeCellValue) {
          return (v.month, v.year);
        }
      }
    }
    return (null, null);
  }

  List<FilaCuadrante> _leerFilas(List<List<String>> celdas, _Cabecera cab, int colNombre) {
    final List<FilaCuadrante> filas = <FilaCuadrante>[];
    for (int f = cab.fila + 1; f < celdas.length; f++) {
      final List<String> fila = celdas[f];
      final String nombre = colNombre < fila.length ? fila[colNombre] : '';
      if (!RegExp('[A-Za-zÁÉÍÓÚÑáéíóúñ]{2,}').hasMatch(nombre)) {
        continue;
      }
      final Map<int, String> codigos = <int, String>{};
      for (int dia = 1; dia <= cab.numeroDias; dia++) {
        final int c = cab.colDia1 + dia - 1;
        final String codigo = normalizarCodigo(c < fila.length ? fila[c] : '');
        if (codigo.isNotEmpty) {
          codigos[dia] = codigo;
        }
      }
      if (codigos.isNotEmpty) {
        filas.add(FilaCuadrante(filaExcel: f + 1, nombre: nombre.trim(), codigos: codigos));
      }
    }
    return filas;
  }

  /// Mayúsculas y sin espacios ("m / t" → "M/T")
  static String normalizarCodigo(String texto) => texto.replaceAll(RegExp(r'\s+'), '').toUpperCase();
}

class _Cabecera {
  const _Cabecera({required this.fila, required this.colDia1, required this.numeroDias});

  final int fila;
  final int colDia1;
  final int numeroDias;
}
