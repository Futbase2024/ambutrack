import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CodigoNacional', () {
    test('acepta un CN real con o sin punto (ejemplo GS1: 8470006524374)', () {
      expect(CodigoNacional.esValido('652437.4'), isTrue);
      expect(CodigoNacional.esValido('6524374'), isTrue);
    });

    test('rechaza dígito de control erróneo y longitudes incorrectas', () {
      expect(CodigoNacional.esValido('652437.5'), isFalse);
      expect(CodigoNacional.esValido('652437'), isFalse);
      expect(CodigoNacional.esValido(null), isFalse);
    });

    test('validar: vacío es válido, mensajes en caso de error', () {
      expect(CodigoNacional.validar(''), isNull);
      expect(CodigoNacional.validar('652437.4'), isNull);
      expect(CodigoNacional.validar('1234'), contains('7 cifras'));
      expect(CodigoNacional.validar('652437.5'), contains('dígito de control'));
    });

    test('coincide solo con búsquedas numéricas', () {
      expect(CodigoNacional.coincide('6524374', '652437.4'), isTrue);
      expect(CodigoNacional.coincide('6524374', '2437'), isTrue);
      expect(CodigoNacional.coincide('6524374', 'suero 2437'), isFalse);
      expect(CodigoNacional.coincide('6524374', '65'), isFalse);
      expect(CodigoNacional.coincide(null, '652437'), isFalse);
    });

    test('normaliza y formatea', () {
      expect(CodigoNacional.normalizar(' 652437.4 '), '6524374');
      expect(CodigoNacional.normalizar('  '), isNull);
      expect(CodigoNacional.formatear('6524374'), '652437.4');
    });
  });
}
