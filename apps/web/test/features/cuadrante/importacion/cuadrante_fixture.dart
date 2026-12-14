import 'package:excel/excel.dart';

/// Genera un .xlsx con la misma estructura que la hoja CUADRANTE de enero 2027:
/// título en D3, días de la semana en la fila 4, "SOCIOS/TRABAJADORES" y días 1..31
/// en la fila 5 (columna F = día 1), nº en columna D y nombre en columna E.
List<int> crearCuadranteEnero2027({Map<String, Map<int, Object>>? personas, bool conOtraPestana = true}) {
  final Excel libro = Excel.createExcel();
  final String porDefecto = libro.getDefaultSheet()!;
  libro.rename(porDefecto, 'CUADRANTE');
  final Sheet hoja = libro['CUADRANTE'];

  void poner(int col, int fila, CellValue valor) =>
      hoja.updateCell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: fila), valor);

  poner(3, 2, TextCellValue('ENERO 2027'));
  const List<String> semana = <String>['V', 'S', 'D', 'L', 'M', 'X', 'J'];
  for (int dia = 1; dia <= 31; dia++) {
    poner(4 + dia, 3, TextCellValue(semana[(dia - 1) % 7]));
    poner(4 + dia, 4, IntCellValue(dia));
  }
  poner(4, 4, TextCellValue('SOCIOS/TRABAJADORES'));

  int fila = 5;
  int numero = 1;
  for (final MapEntry<String, Map<int, Object>> p in (personas ?? personasEjemplo).entries) {
    poner(3, fila, IntCellValue(numero++));
    poner(4, fila, TextCellValue(p.key));
    p.value.forEach((int dia, Object codigo) {
      poner(4 + dia, fila, codigo is int ? IntCellValue(codigo) : TextCellValue(codigo.toString()));
    });
    fila++;
  }

  if (conOtraPestana) {
    libro['GUARDIAS'].updateCell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0), TextCellValue('GUARDIAS'));
  }
  return libro.encode()!;
}

Map<int, Object> _rango(int desde, int hasta, Object codigo) => <int, Object>{
  for (int d = desde; d <= hasta; d++) d: codigo,
};

/// Personas de ejemplo copiadas de la foto (números como enteros, igual que en Sheets)
final Map<String, Map<int, Object>> personasEjemplo = <String, Map<int, Object>>{
  'JOSE MARIA MORA LOPEZ': _rango(1, 31, 'BJ'),
  'J.ANTONIO MARRERO': <int, Object>{2: 15, 4: 'T', 5: 'T', 6: 13, 7: 22, 11: 'M', 12: 8},
  'MANUEL NUÑEZ FERIA': <int, Object>{},
  'JUAN ANTONIO TOLEDO LORA': <int, Object>{..._rango(1, 14, 'V'), 15: 'M', 17: 'N', 18: 6, 19: 'N', 20: 'N', 21: 'N'},
  'MIGUEL ANGEL FERNANDEZ BARRIOS': <int, Object>{
    3: 'APx',
    4: 'XX',
    13: 'm / t',
    ..._rango(22, 28, 'V'),
    29: 2026,
    30: 2027,
    31: 'V',
  },
};
