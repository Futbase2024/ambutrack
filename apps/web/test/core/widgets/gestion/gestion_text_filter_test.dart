import 'package:ambutrack_web/core/widgets/gestion/gestion_grid.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_text_filter.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('GestionTextFilter.matches', () {
    test('vacío acepta todo', () {
      expect(GestionTextFilter.matches('Lo que sea', '  '), isTrue);
    });

    test('contiene sin mayúsculas ni acentos', () {
      expect(GestionTextFilter.matches('Juan García López', 'garcia'), isTrue);
      expect(GestionTextFilter.matches('ANDRES NUÑEZ', 'nuñez'), isTrue);
      expect(GestionTextFilter.matches('Juan García López', 'pérez'), isFalse);
    });

    test('operadores numéricos y rangos', () {
      expect(GestionTextFilter.matches('76', '>30'), isTrue);
      expect(GestionTextFilter.matches('26', '>30'), isFalse);
      expect(GestionTextFilter.matches('65', '>=65'), isTrue);
      expect(GestionTextFilter.matches('17', '<18'), isTrue);
      expect(GestionTextFilter.matches('26', '=26'), isTrue);
      expect(GestionTextFilter.matches('26', '20-40'), isTrue);
      expect(GestionTextFilter.matches('76', '20 - 40'), isFalse);
      expect(GestionTextFilter.matches('1.234,50 €', '>1000'), isTrue);
    });

    test('fechas: contiene, comparación y rangos', () {
      expect(GestionTextFilter.matches('23/11/2026', '11/2026'), isTrue);
      expect(GestionTextFilter.matches('23/11/2026', '>01/11/2026'), isTrue);
      expect(GestionTextFilter.matches('23/11/2026 08:00', '01/11/2026-15/11/2026'), isFalse);
      expect(GestionTextFilter.matches('10/11/2026', '01/11/2026-15/11/2026'), isTrue);
    });

    test('teléfonos por dígitos ignorando espacios', () {
      expect(GestionTextFilter.matches('607 44 97 44', '6074497'), isTrue);
      expect(GestionTextFilter.matches('607 44 97 44', '44 97'), isTrue);
      expect(GestionTextFilter.matches('607 44 97 44', '607-449'), isTrue);
    });

    test('texto con guion que no es rango', () {
      expect(GestionTextFilter.matches('PAC-0219C', 'pac-02'), isTrue);
    });
  });

  group('GestionColumnFilters con textos', () {
    final List<GestionColumn<Map<String, String>>> columnas = <GestionColumn<Map<String, String>>>[
      GestionColumn<Map<String, String>>(
        label: 'Nombre',
        cell: (Map<String, String> m) => const SizedBox.shrink(),
        filterValue: (Map<String, String> m) => m['nombre']!,
      ),
      GestionColumn<Map<String, String>>(
        label: 'Edad',
        cell: (Map<String, String> m) => const SizedBox.shrink(),
        filterValue: (Map<String, String> m) => m['edad']!,
      ),
    ];
    final List<Map<String, String>> filas = <Map<String, String>>[
      <String, String>{'nombre': 'Juan García', 'edad': '76'},
      <String, String>{'nombre': 'Juan Gómez', 'edad': '26'},
      <String, String>{'nombre': 'Ramona Villa', 'edad': '26'},
    ];

    test('combina columnas (Y) y se limpia con texto vacío', () {
      final GestionColumnFilters f = const GestionColumnFilters().withText(0, 'juan').withText(1, '>30');
      expect(f.apply(filas, columnas).length, 1);
      expect(f.isActive(1), isTrue);
      expect(f.describe(columnas), <String>['Nombre «juan»', 'Edad «>30»']);

      final GestionColumnFilters sinEdad = f.withText(1, ' ');
      expect(sinEdad.apply(filas, columnas).length, 2);
      expect(sinEdad.withText(0, '').isEmpty, isTrue);
    });
  });
}
