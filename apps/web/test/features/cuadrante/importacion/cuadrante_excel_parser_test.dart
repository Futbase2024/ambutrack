import 'package:ambutrack_web/features/cuadrante/importacion/domain/cuadrante_excel_parser.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/domain/importacion_entities.dart';
import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';

import 'cuadrante_fixture.dart';

void main() {
  const CuadranteExcelParser parser = CuadranteExcelParser();

  group('CuadranteExcelParser', () {
    late HojaCuadrante hoja;

    setUp(() {
      hoja = parser.parse(crearCuadranteEnero2027());
    });

    test('detecta mes, año, pestaña y número de días', () {
      expect(hoja.nombreHoja, 'CUADRANTE');
      expect(hoja.mes, 1);
      expect(hoja.anio, 2027);
      expect(hoja.numeroDias, 31);
    });

    test('lista las pestañas del libro', () {
      expect(parser.nombresHojas(crearCuadranteEnero2027()), containsAll(<String>['CUADRANTE', 'GUARDIAS']));
    });

    test('omite filas sin ningún código (fila negra)', () {
      expect(hoja.filas.map((FilaCuadrante f) => f.nombre), isNot(contains('MANUEL NUÑEZ FERIA')));
      expect(hoja.filas, hasLength(4));
    });

    test('lee números como texto sin decimales y guarda la fila del Excel', () {
      final FilaCuadrante marrero = hoja.filas.firstWhere((FilaCuadrante f) => f.nombre == 'J.ANTONIO MARRERO');
      expect(marrero.filaExcel, 7);
      expect(marrero.codigos, <int, String>{2: '15', 4: 'T', 5: 'T', 6: '13', 7: '22', 11: 'M', 12: '8'});
    });

    test('normaliza códigos con espacios y minúsculas', () {
      final FilaCuadrante miguel = hoja.filas.last;
      expect(miguel.codigos[13], 'M/T');
      expect(miguel.codigos[3], 'APX');
      expect(miguel.codigos[29], '2026');
    });

    test('elige la pestaña pedida y avisa si no existe', () {
      expect(
        () => parser.parse(crearCuadranteEnero2027(), hoja: 'NO EXISTE'),
        throwsA(isA<CuadranteFormatoException>()),
      );
    });

    test('avisa si la pestaña no tiene fila de días', () {
      expect(
        () => parser.parse(crearCuadranteEnero2027(), hoja: 'GUARDIAS'),
        throwsA(isA<CuadranteFormatoException>()),
      );
    });

    test('rechaza archivos que no son Excel', () {
      expect(() => parser.parse(<int>[1, 2, 3, 4]), throwsA(isA<CuadranteFormatoException>()));
    });

    test('textoCelda convierte dobles enteros sin ".0"', () {
      expect(CuadranteExcelParser.textoCelda(const DoubleCellValue(8)), '8');
      expect(CuadranteExcelParser.textoCelda(null), '');
    });
  });
}
