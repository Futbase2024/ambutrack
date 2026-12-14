import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/domain/vehiculo_habitual.dart';
import 'package:flutter_test/flutter_test.dart';

TurnoVehiculoEntity _t(String persona, String vehiculo, int dia) =>
    TurnoVehiculoEntity(idPersonal: persona, idVehiculo: vehiculo, fechaInicio: DateTime(2026, 12, dia));

void main() {
  const CalculadorVehiculoHabitual calculador = CalculadorVehiculoHabitual();

  test('elige el vehículo más usado y lista los demás por uso', () {
    final Map<String, VehiculoHabitual> r = calculador.calcular(<TurnoVehiculoEntity>[
      _t('a', 'v1', 1),
      _t('a', 'v2', 2),
      _t('a', 'v1', 3),
      _t('a', 'v3', 4),
      _t('a', 'v2', 5),
      _t('a', 'v1', 6),
    ]);
    expect(r['a'], const VehiculoHabitual(idVehiculo: 'v1', turnos: 3, total: 6, otros: <String>['v2', 'v3']));
  });

  test('si empatan gana el llevado más recientemente', () {
    final Map<String, VehiculoHabitual> r = calculador.calcular(<TurnoVehiculoEntity>[
      _t('a', 'v1', 10),
      _t('a', 'v2', 3),
      _t('a', 'v2', 12),
      _t('a', 'v1', 1),
    ]);
    expect(r['a']!.idVehiculo, 'v2');
  });

  test('calcula cada persona por separado e ignora filas vacías', () {
    final Map<String, VehiculoHabitual> r = calculador.calcular(<TurnoVehiculoEntity>[
      _t('a', 'v1', 1),
      _t('b', 'v2', 1),
      _t('b', '', 2),
    ]);
    expect(r.keys, unorderedEquals(<String>['a', 'b']));
    expect(r['b'], const VehiculoHabitual(idVehiculo: 'v2', turnos: 1, total: 1));
  });
}
