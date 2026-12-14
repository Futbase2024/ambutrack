import 'package:ambutrack_web/features/cuadrante/importacion/domain/emparejador_personal.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final EmparejadorPersonal emparejador = EmparejadorPersonal(
    personal: const <PersonaCandidata>[
      PersonaCandidata(id: '1', nombreCompleto: 'José María Mora López'),
      PersonaCandidata(id: '2', nombreCompleto: 'José Antonio Marrero Sánchez'),
      PersonaCandidata(id: '3', nombreCompleto: 'Juan Manuel Rodríguez Zamora'),
      PersonaCandidata(id: '4', nombreCompleto: 'José Manuel Serrano Fernández'),
      PersonaCandidata(id: '5', nombreCompleto: 'Manuel Núñez Feria'),
      PersonaCandidata(id: '6', nombreCompleto: 'Juan Manuel Rey Romero'),
      PersonaCandidata(id: '7', nombreCompleto: 'Juan Manuel Gómez Giraldo'),
    ],
    alias: const <String, String>{'el de prueba': '5'},
  );

  test('normalizar quita tildes, puntos y espacios dobles', () {
    expect(EmparejadorPersonal.normalizar('  J.Antonio  Núñez '), 'J ANTONIO NUNEZ');
  });

  test('nombre exacto sin tildes', () {
    final ResultadoEmparejamiento r = emparejador.emparejar('JOSE MARIA MORA LOPEZ');
    expect(r.metodo, MetodoEmparejamiento.exacto);
    expect(r.personalId, '1');
  });

  test('inicial pegada con punto y sin segundo apellido', () {
    final ResultadoEmparejamiento r = emparejador.emparejar('J.ANTONIO MARRERO');
    expect(r.metodo, MetodoEmparejamiento.aproximado);
    expect(r.personalId, '2');
  });

  test('inicial de apellido', () {
    expect(emparejador.emparejar('JUAN MANUEL R. ZAMORA').personalId, '3');
  });

  test('abreviatura FDEZ.', () {
    expect(emparejador.emparejar('J.MANUEL SERRANO FDEZ.').personalId, '4');
  });

  test('alias guardado tiene prioridad', () {
    final ResultadoEmparejamiento r = emparejador.emparejar('El de Prueba');
    expect(r.metodo, MetodoEmparejamiento.alias);
    expect(r.personalId, '5');
  });

  test('varias personas encajan igual → ambiguo con candidatos', () {
    final ResultadoEmparejamiento r = emparejador.emparejar('JUAN MANUEL');
    expect(r.metodo, MetodoEmparejamiento.ambiguo);
    expect(r.candidatos.map((PersonaCandidata p) => p.id), containsAll(<String>['3', '6', '7']));
  });

  test('nadie encaja', () {
    expect(emparejador.emparejar('PEPE PEREZ').metodo, MetodoEmparejamiento.ninguno);
  });
}
