import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/optimizador_ruta_compartida.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/ruta_compartida_modelos.dart';
import 'package:flutter_test/flutter_test.dart';

/// Segundos desde las 00:00
double _h(int hora, int minuto) => (hora * 3600 + minuto * 60).toDouble();

const PuntoRuta _x = PuntoRuta(latitud: 0, longitud: 0);

PasajeroRuta _p(String id, int hora, int minuto) =>
    PasajeroRuta(id: id, nombre: id, recogida: _x, destino: _x, citaSegundos: _h(hora, minuto));

/// Nodos: 0 salida, 1 recoger A, 2 dejar A, 3 recoger B, 4 dejar B (= mismo hospital).
/// Compartir (S→A→B→hospital) tarda 45 min; por separado (S→A→hospital→B→hospital) 55.
/// Directo: A tarda 10 min al hospital y B 20; nadie se recoge más de 30 min antes de eso.
final MatrizTiempos _matriz = MatrizTiempos(<List<double>>[
  for (final List<int> fila in <List<int>>[
    <int>[0, 5, 12, 22, 12],
    <int>[5, 0, 10, 20, 10],
    <int>[12, 10, 0, 20, 0],
    <int>[22, 20, 20, 0, 20],
    <int>[12, 10, 0, 20, 0],
  ])
    <double>[for (final int min in fila) min * 60.0],
]);

const OptimizadorRutaCompartida _opt = OptimizadorRutaCompartida(paradaSegundos: 0, paradaCamillaSegundos: 0);

List<String> _orden(RutaCompartida r) =>
    r.paradas.map((ParadaRuta p) => '${p.esRecogida ? '+' : '-'}${p.pasajero.id}').toList();

RutaCompartida _optimizar({required int citaB, double? salidaMinima}) => _opt.optimizar(
  pasajeros: <PasajeroRuta>[_p('A', 10, 0), _p('B', 10 + citaB ~/ 60, citaB % 60)],
  matriz: _matriz,
  capacidad: const CapacidadVehiculo(camillas: 1, asientos: 4),
  salidaMinimaSegundos: salidaMinima,
);

void main() {
  group('OptimizadorRutaCompartida · citas en destino', () {
    test('con citas cercanas los junta y sale para que A llegue a su hora', () {
      final RutaCompartida r = _optimizar(citaB: 15);

      expect(_orden(r), <String>['+A', '+B', '-A', '-B']);
      expect(r.salidaSegundos, _h(9, 15));
      expect(r.avisos, isEmpty);
    });

    test('no recoge horas antes al que tiene la cita más tarde: deja a A y espera', () {
      final RutaCompartida r = _optimizar(citaB: 180);

      expect(_orden(r), <String>['+A', '-A', '+B', '-B']);
      expect(r.salidaSegundos, _h(9, 45));
      expect(r.paradas[2].esperaSegundos, 110 * 60);
      expect(r.avisos, <String>['Espera de 110 min antes de recoger a B: quizá convenga otro vehículo']);
    });

    test('un retraso dentro del margen se admite, pero se avisa', () {
      final RutaCompartida r = _optimizar(citaB: 15, salidaMinima: _h(9, 25));

      expect(_orden(r), <String>['+A', '+B', '-A', '-B']);
      expect(r.avisos, <String>['A llegaría 10 min tarde a su cita']);
    });

    test('si ningún orden cumple, elige el que menos retrasa y avisa del margen', () {
      final RutaCompartida r = _optimizar(citaB: 15, salidaMinima: _h(9, 45));

      expect(_orden(r), <String>['+A', '-A', '+B', '-B']);
      expect(r.avisos, <String>['B llegaría 25 min tarde a su cita (supera el margen de 15 min)']);
    });
  });
}
