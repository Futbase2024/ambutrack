import 'dart:convert';
import 'dart:math' as math;

import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/matriz_tiempos_osrm.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/optimizador_ruta_compartida.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/ruta_compartida_modelos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Puntos sobre una recta: el tiempo entre dos es |x1 - x2| minutos
const PuntoRuta _p0 = PuntoRuta(latitud: 0, longitud: 0);

PasajeroRuta _pasajero(String id, double recogida, double destino, {bool camilla = false}) => PasajeroRuta(
  id: id,
  nombre: id,
  recogida: PuntoRuta(latitud: recogida, longitud: 0),
  destino: PuntoRuta(latitud: destino, longitud: 0),
  camilla: camilla,
);

/// Matriz con la convención salida + (recogida, destino) por pasajero
MatrizTiempos _matriz(List<PasajeroRuta> ps) {
  final List<double> x = <double>[
    _p0.latitud,
    for (final PasajeroRuta p in ps) ...<double>[p.recogida.latitud, p.destino.latitud],
  ];
  return MatrizTiempos(<List<double>>[
    for (final double a in x) <double>[for (final double b in x) (a - b).abs() * 60],
  ]);
}

const OptimizadorRutaCompartida _sinParadas = OptimizadorRutaCompartida(paradaSegundos: 0, paradaCamillaSegundos: 0);

/// Cada paciente se recoge antes de dejarlo y aparece exactamente dos veces
void _compruebaPrecedencia(RutaCompartida r, int pasajeros) {
  expect(r.paradas.length, 2 * pasajeros);
  final Set<String> recogidos = <String>{};
  for (final ParadaRuta p in r.paradas) {
    if (p.esRecogida) {
      expect(recogidos.add(p.pasajero.id), isTrue);
    } else {
      expect(recogidos.contains(p.pasajero.id), isTrue, reason: '${p.pasajero.id} se deja sin recoger');
    }
  }
}

void main() {
  group('OptimizadorRutaCompartida', () {
    test('recoge a los dos y los deja juntos en el hospital', () {
      final List<PasajeroRuta> ps = <PasajeroRuta>[_pasajero('A', 1, 10), _pasajero('B', 2, 10)];
      final RutaCompartida r = _sinParadas.optimizar(
        pasajeros: ps,
        matriz: _matriz(ps),
        capacidad: const CapacidadVehiculo(camillas: 1, asientos: 4),
      );

      expect(r.optima, isTrue);
      expect(r.paradas.take(2).every((ParadaRuta p) => p.esRecogida), isTrue);
      expect(r.minutosTotales, 10);
      // Por separado: 0→1→10→2→10 = 1 + 9 + 8 + 8
      expect(r.segundosPorSeparado, 26 * 60);
      expect(r.minutosAhorrados, 16);
      expect(r.paradas.map((ParadaRuta p) => p.aBordo).toList(), <int>[1, 2, 1, 0]);
    });

    test('no lleva dos camillas si el vehículo solo tiene una (capacidad por defecto)', () {
      final List<PasajeroRuta> ps = <PasajeroRuta>[
        _pasajero('A', 1, 10, camilla: true),
        _pasajero('B', 2, 10, camilla: true),
      ];
      final RutaCompartida r = _sinParadas.optimizar(
        pasajeros: ps,
        matriz: _matriz(ps),
      );

      _compruebaPrecedencia(r, 2);
      expect(r.paradas.every((ParadaRuta p) => p.aBordo <= 1), isTrue);
      expect(r.avisos, isEmpty);
    });

    test('avisa si un paciente no cabe ni solo, pero calcula la ruta', () {
      final List<PasajeroRuta> ps = <PasajeroRuta>[_pasajero('A', 1, 10, camilla: true)];
      final RutaCompartida r = _sinParadas.optimizar(
        pasajeros: ps,
        matriz: _matriz(ps),
        capacidad: const CapacidadVehiculo(camillas: 0, asientos: 4),
      );

      expect(r.avisos, hasLength(1));
      _compruebaPrecedencia(r, 1);
    });

    test('suma el tiempo de parada (camilla más larga)', () {
      final List<PasajeroRuta> ps = <PasajeroRuta>[_pasajero('A', 1, 10, camilla: true)];
      const OptimizadorRutaCompartida o = OptimizadorRutaCompartida();
      final RutaCompartida r = o.optimizar(pasajeros: ps, matriz: _matriz(ps));

      expect(r.segundosTotales, 10 * 60 + 2 * 600);
      expect(r.paradas.last.llegadaSegundos, 10 * 60 + 600);
    });

    test('la aproximación respeta las reglas y no mejora al óptimo', () {
      final math.Random rnd = math.Random(7);
      final List<PasajeroRuta> ps = <PasajeroRuta>[
        for (int i = 0; i < 5; i++) _pasajero('P$i', rnd.nextDouble() * 20, rnd.nextDouble() * 20),
      ];
      final RutaCompartida optima = _sinParadas.optimizar(pasajeros: ps, matriz: _matriz(ps));
      final RutaCompartida aprox = const OptimizadorRutaCompartida(
        paradaSegundos: 0,
        paradaCamillaSegundos: 0,
        maxExhaustivo: 0,
      ).optimizar(pasajeros: ps, matriz: _matriz(ps));

      expect(optima.optima, isTrue);
      expect(aprox.optima, isFalse);
      _compruebaPrecedencia(optima, 5);
      _compruebaPrecedencia(aprox, 5);
      expect(aprox.paradas.every((ParadaRuta p) => p.aBordo <= 2), isTrue);
      expect(aprox.segundosTotales, greaterThanOrEqualTo(optima.segundosTotales - 0.5));
      expect(optima.segundosTotales, lessThanOrEqualTo(optima.segundosPorSeparado));
    });

    test('con muchos pacientes usa la aproximación y devuelve todas las paradas', () {
      final math.Random rnd = math.Random(3);
      final List<PasajeroRuta> ps = <PasajeroRuta>[
        for (int i = 0; i < 9; i++) _pasajero('P$i', rnd.nextDouble() * 30, rnd.nextDouble() * 30),
      ];
      final RutaCompartida r = _sinParadas.optimizar(pasajeros: ps, matriz: _matriz(ps));

      expect(r.optima, isFalse);
      _compruebaPrecedencia(r, 9);
    });

    test('sin pacientes devuelve una ruta vacía', () {
      final RutaCompartida r = _sinParadas.optimizar(pasajeros: const <PasajeroRuta>[], matriz: _matriz(const <PasajeroRuta>[]));
      expect(r.paradas, isEmpty);
    });

    test('rechaza una matriz de tamaño incorrecto', () {
      final List<PasajeroRuta> ps = <PasajeroRuta>[_pasajero('A', 1, 10)];
      expect(
        () => _sinParadas.optimizar(pasajeros: ps, matriz: const MatrizTiempos(<List<double>>[<double>[0]])),
        throwsArgumentError,
      );
    });
  });

  group('MatrizTiemposOsrm', () {
    const List<PuntoRuta> puntos = <PuntoRuta>[
      PuntoRuta(latitud: 36.25, longitud: -5.96),
      PuntoRuta(latitud: 36.18, longitud: -5.92),
    ];

    test('lee las duraciones y usa la estimación si falta un tramo', () async {
      late Uri pedida;
      final MockClient client = MockClient((http.Request req) async {
        pedida = req.url;
        return http.Response(
          jsonEncode(<String, dynamic>{
            'code': 'Ok',
            'durations': <List<num?>>[
              <num?>[0, 420.5],
              <num?>[null, 0],
            ],
          }),
          200,
        );
      });

      final MatrizTiempos m = await MatrizTiemposOsrm(client: client).matriz(puntos);

      expect(pedida.path, '/table/v1/driving/-5.96,36.25;-5.92,36.18');
      expect(pedida.queryParameters['annotations'], 'duration');
      expect(m.entre(0, 1), 420.5);
      expect(m.entre(1, 0), closeTo(MatrizTiemposOsrm.segundosRespaldo(puntos[1], puntos[0]), 0.001));
      expect(m.entre(1, 0), greaterThan(0));
    });

    test('lanza error si OSRM no responde Ok', () async {
      final MockClient client = MockClient((_) async => http.Response('{"code":"InvalidQuery"}', 200));
      expect(() => MatrizTiemposOsrm(client: client).matriz(puntos), throwsException);
    });
  });
}
