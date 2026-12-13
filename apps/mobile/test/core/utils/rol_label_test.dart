import 'package:ambutrack_mobile/core/utils/rol_label.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('rolFichaSinVehiculo', () {
    test('roles de oficina fichan sin vehículo (incluido administrativo)', () {
      expect(rolFichaSinVehiculo(<String>['administrativo']), isTrue);
      expect(rolFichaSinVehiculo(<String>['jefe_trafico', 'coordinador']), isTrue);
    });

    test('con algún rol de ambulancia pasa por el asistente completo', () {
      expect(rolFichaSinVehiculo(<String>['admin', 'conductor']), isFalse);
      expect(rolFichaSinVehiculo(<String>['tecnico']), isFalse);
    });

    test('la categoría operativa de la ficha manda sobre el rol', () {
      expect(rolFichaSinVehiculo(<String>['admin'], categoria: 'TES'), isFalse);
    });

    test('sin roles no se considera oficina', () {
      expect(rolFichaSinVehiculo(<String>[]), isFalse);
    });
  });

  group('rolGestionaIncidencias (multirol)', () {
    test('basta con un rol extra que gestione', () {
      expect(rolGestionaIncidencias(<String>['conductor', 'jefe_trafico']), isTrue);
    });

    test('roles sin gestión no pueden', () {
      expect(rolGestionaIncidencias(<String>['conductor', 'tecnico']), isFalse);
    });
  });

  test('rolLabel conoce sanitario y administrativo', () {
    expect(rolLabel('sanitario'), 'Sanitario/a');
    expect(rolLabel('administrativo'), 'Administrativo/a');
  });
}
