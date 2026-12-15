import 'package:ambutrack_web/features/turnos/domain/services/categoria_vehiculo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('categoriaLlevaVehiculo', () {
    test('conductor, técnico y TES llevan vehículo (con o sin tilde, mayúsculas o no)', () {
      for (final String c in <String>[
        'CONDUCTOR',
        'TECNICO',
        'Técnico en Emergencias Sanitarias',
        'TES',
        ' tes ',
      ]) {
        expect(categoriaLlevaVehiculo(c), isTrue, reason: c);
      }
    });

    test('el resto de categorías no llevan vehículo', () {
      for (final String c in <String>[
        'JEFE DE TRAFICO 1ª',
        'ADMINISTRATIVO',
        'COORDINADOR',
        'MEDICO',
        'ENFERMERO',
        'MECANICO',
        '📋 Programado',
      ]) {
        expect(categoriaLlevaVehiculo(c), isFalse, reason: c);
      }
    });

    test('sin categoría se asume que sí (no se oculta el vehículo por falta de datos)', () {
      expect(categoriaLlevaVehiculo(null), isTrue);
      expect(categoriaLlevaVehiculo('   '), isTrue);
    });
  });
}
