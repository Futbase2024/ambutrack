import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_vehiculo/linea_tiempo_recorrido.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_vehiculo/recorrido_vehiculo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

void main() {
  final DateTime dia = DateTime(2026, 12, 18);
  const LatLng casaA = LatLng(36.27, -6.09);
  const LatLng casaB = LatLng(36.25, -6.05);
  const LatLng hospital = LatLng(36.25, -5.97);

  TrasladoEntity traslado(String id, int h, int m, {int? recoger, int? dejar}) => TrasladoEntity(
        id: id,
        idPersonalConductor: 'c1',
        horaProgramada: DateTime(2026, 12, 18, h, m),
        rutaOrdenRecogida: recoger,
        rutaOrdenEntrega: dejar,
      );

  LatLng? punto(TrasladoEntity t, {required bool origen}) =>
      origen ? (t.id == 'a' ? casaA : casaB) : hospital;

  group('RecorridoVehiculo', () {
    test('ruta compartida respeta su orden', () {
      final RecorridoVehiculo r = RecorridoVehiculo.porConductor(<TrasladoEntity>[
        traslado('a', 10, 0, recoger: 1, dejar: 3),
        traslado('b', 10, 15, recoger: 2, dejar: 4),
      ], punto)['c1']!;
      expect(r.paradas.map((ParadaRecorrido p) => '${p.traslado.id}${p.recoger ? 'R' : 'D'}'), <String>[
        'aR',
        'bR',
        'aD',
        'bD',
      ]);
    });

    test('sin ruta compartida va por hora: recoger y dejar cada uno', () {
      final RecorridoVehiculo r = RecorridoVehiculo.porConductor(<TrasladoEntity>[
        traslado('b', 11, 0),
        traslado('a', 9, 0),
      ], punto)['c1']!;
      expect(r.paradas.map((ParadaRecorrido p) => '${p.traslado.id}${p.recoger ? 'R' : 'D'}'), <String>[
        'aR',
        'aD',
        'bR',
        'bD',
      ]);
    });
  });

  group('LineaTiempoRecorrido.planificada', () {
    final RecorridoVehiculo r = RecorridoVehiculo.porConductor(<TrasladoEntity>[
      traslado('a', 10, 0, recoger: 1, dejar: 3),
      traslado('b', 11, 0, recoger: 2, dejar: 4),
    ], punto)['c1']!;
    final LineaTiempoRecorrido l = LineaTiempoRecorrido.planificada(geometria: const <LatLng>[], paradas: r.paradas, dia: dia);

    test('empieza a la hora de la primera recogida y espera a la siguiente', () {
      expect(l.inicio, DateTime(2026, 12, 18, 10));
      // Llega antes a la segunda recogida: espera a las 11:00
      expect(l.llegadas[1], DateTime(2026, 12, 18, 11));
      expect(l.llegadas[2].isAfter(l.llegadas[1]), isTrue);
    });

    test('posición: en la parada al llegar y entre paradas al viajar', () {
      expect(l.posicion(l.inicio), casaA);
      expect(l.posicion(DateTime(2026, 12, 18, 10, 30)), casaB);
      final LatLng? medio = l.posicion(l.llegadas[1].add(const Duration(minutes: 7)));
      expect(medio!.longitude, greaterThan(casaB.longitude));
      expect(medio.longitude, lessThan(hospital.longitude));
    });

    test('paradaEn indica la última alcanzada', () {
      expect(l.paradaEn(l.inicio.subtract(const Duration(minutes: 1))), -1);
      expect(l.paradaEn(DateTime(2026, 12, 18, 10, 30)), 0);
      expect(l.paradaEn(l.fin), 3);
    });
  });

  test('GPS: posiciones reales en orden cronológico', () {
    final LineaTiempoRecorrido l = LineaTiempoRecorrido.gps(<UbicacionVehiculoEntity>[
      UbicacionVehiculoEntity(vehiculoId: 'v', timestamp: DateTime(2026, 12, 18, 10, 10), latitud: 2, longitud: 2),
      UbicacionVehiculoEntity(vehiculoId: 'v', timestamp: DateTime(2026, 12, 18, 10), latitud: 0, longitud: 0),
    ]);
    expect(l.posicion(DateTime(2026, 12, 18, 10, 5)), const LatLng(1, 1));
    expect(l.llegadas, isEmpty);
  });
}
