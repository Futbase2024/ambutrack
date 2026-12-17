import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/services/routing_service.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/calculo_ruta_compartida.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/optimizador_ruta_compartida.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/resolutor_puntos_ruta.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/ruta_compartida_modelos.dart';
import 'package:flutter_test/flutter_test.dart';

/// Puntos sobre una recta (latitud = posición en minutos), sin red
class _ResolutorFalso extends ResolutorPuntosRuta {
  _ResolutorFalso(this.posiciones) : super(lugar: _lugar);

  /// id → (recogida, destino); sin entrada = no se puede ubicar
  final Map<String, (double, double)> posiciones;

  static String _lugar(TrasladoEntity t, {required bool origen}) => origen ? 'ORIGEN ${t.id}' : 'DESTINO ${t.id}';

  @override
  Future<PuntosResueltos> resolver(List<TrasladoEntity> traslados, {required String Function(TrasladoEntity) nombre}) async {
    return PuntosResueltos(
      <PuntosTraslado>[
        for (final TrasladoEntity t in traslados)
          if (posiciones[t.id] case (final double a, final double b))
            PuntosTraslado(
              traslado: t,
              recogida: PuntoRuta(latitud: a, longitud: 0),
              destino: PuntoRuta(latitud: b, longitud: 0),
            ),
      ],
      <String>[
        for (final TrasladoEntity t in traslados)
          if (!posiciones.containsKey(t.id)) 'No se ha podido ubicar ${nombre(t)}',
      ],
    );
  }
}

/// Tiempo = |Δlatitud| minutos
class _MatrizRecta implements ProveedorMatrizTiempos {
  @override
  Future<MatrizTiempos> matriz(List<PuntoRuta> puntos) async => MatrizTiempos(<List<double>>[
    for (final PuntoRuta a in puntos) <double>[for (final PuntoRuta b in puntos) (a.latitud - b.latitud).abs() * 60],
  ]);
}

/// Sin trazado por carretera
class _SinTrazado extends RoutingService {
  @override
  Future<RutaCalculada> calcularRutaConWaypoints({
    required RutaPunto origen,
    required List<RutaPunto> waypoints,
    required RutaPunto destino,
  }) async => throw Exception('sin red');
}

TrasladoEntity _t(String id, {String estado = 'asignado', int hora = 10, DateTime? cita}) => TrasladoEntity(
  id: id,
  estado: estado,
  horaProgramada: DateTime(2026, 12, 18, hora),
  horaCita: cita,
);

void main() {
  final DateTime dia = DateTime(2026, 12, 18);

  CalculoRutaCompartida calculo(Map<String, (double, double)> posiciones) => CalculoRutaCompartida(
    resolutor: _ResolutorFalso(posiciones),
    matriz: _MatrizRecta(),
    routing: _SinTrazado(),
    optimizador: const OptimizadorRutaCompartida(paradaSegundos: 0, paradaCamillaSegundos: 0),
  );

  test('junta a dos pacientes con destino común y calcula el orden a guardar', () async {
    final PropuestaRutaCompartida p = await calculo(<String, (double, double)>{'A': (1, 10), 'B': (2, 10)}).calcular(
      traslados: <TrasladoEntity>[_t('A'), _t('B')],
      nombre: (TrasladoEntity t) => t.id,
      capacidad: const CapacidadVehiculo(camillas: 1, asientos: 4),
      dia: dia,
      posicion: const PuntoRuta(latitud: 0, longitud: 0),
    );

    expect(p.salidaGps, isTrue);
    expect(p.geometria, isNull);
    expect(p.ruta.minutosTotales, 10);
    expect(p.orden, <OrdenRutaTrasladoEntity>[
      OrdenRutaTrasladoEntity(trasladoId: 'A', ordenRecogida: 1, ordenEntrega: 3, horaRecogida: DateTime(2026, 12, 18, 9, 59)),
      OrdenRutaTrasladoEntity(trasladoId: 'B', ordenRecogida: 2, ordenEntrega: 4, horaRecogida: DateTime(2026, 12, 18, 10)),
    ]);
    // Sin hora de cita, las 10:00 son la RECOGIDA: se recogen hacia las 10:00 y se llega a las 10:08
    expect(p.horaSalida, DateTime(2026, 12, 18, 9, 58));
    expect(p.horaDe(p.ruta.paradas.last), DateTime(2026, 12, 18, 10, 8));
    expect(p.avisos, isEmpty);
  });

  test('con hora de cita, sale para que todos lleguen a la cita', () async {
    final PropuestaRutaCompartida p = await calculo(<String, (double, double)>{'A': (1, 10), 'B': (2, 10)}).calcular(
      traslados: <TrasladoEntity>[
        _t('A', hora: 9, cita: DateTime(2026, 12, 18, 10)),
        _t('B', hora: 9, cita: DateTime(2026, 12, 18, 10)),
      ],
      nombre: (TrasladoEntity t) => t.id,
      capacidad: const CapacidadVehiculo(camillas: 1, asientos: 4),
      dia: dia,
      posicion: const PuntoRuta(latitud: 0, longitud: 0),
    );

    expect(p.horaSalida, DateTime(2026, 12, 18, 9, 50));
    expect(p.horaDe(p.ruta.paradas.last), DateTime(2026, 12, 18, 10));
    expect(p.avisos, isEmpty);
  });

  test('reordenar a mano recalcula horas y rechaza dejar antes de recoger', () async {
    final CalculoRutaCompartida c = calculo(<String, (double, double)>{'A': (1, 10), 'B': (2, 10)});
    final PropuestaRutaCompartida p = await c.calcular(
      traslados: <TrasladoEntity>[_t('A'), _t('B')],
      nombre: (TrasladoEntity t) => t.id,
      capacidad: const CapacidadVehiculo(camillas: 1, asientos: 4),
      dia: dia,
      posicion: const PuntoRuta(latitud: 0, longitud: 0),
    );
    final List<ParadaRuta> optimo = p.ruta.paradas;

    // B antes que A: se recoge a B primero y el orden guardado cambia
    final PropuestaRutaCompartida? manual = await c.reordenar(p, <ParadaRuta>[
      optimo.firstWhere((ParadaRuta x) => x.pasajero.id == 'B' && x.esRecogida),
      optimo.firstWhere((ParadaRuta x) => x.pasajero.id == 'A' && x.esRecogida),
      ...optimo.where((ParadaRuta x) => !x.esRecogida),
    ]);
    expect(manual, isNotNull);
    expect(manual!.orden.firstWhere((OrdenRutaTrasladoEntity o) => o.trasladoId == 'B').ordenRecogida, 1);
    expect(manual.orden.firstWhere((OrdenRutaTrasladoEntity o) => o.trasladoId == 'A').ordenRecogida, 2);

    // Dejar a A antes de recogerlo no es válido
    final PropuestaRutaCompartida? invalido = await c.reordenar(p, optimo.reversed.toList());
    expect(invalido, isNull);
  });

  test('deja fuera los traslados en curso y los que no se ubican, con aviso', () async {
    final PropuestaRutaCompartida p = await calculo(<String, (double, double)>{'A': (1, 10), 'C': (3, 8)}).calcular(
      traslados: <TrasladoEntity>[_t('A'), _t('B'), _t('C', estado: 'en_origen')],
      nombre: (TrasladoEntity t) => t.id,
      capacidad: CapacidadVehiculo.porDefecto,
      dia: dia,
    );

    expect(p.traslados.keys, <String>['A']);
    expect(p.avisos, hasLength(3)); // C en curso, B sin ubicar, sin GPS
    expect(p.salidaGps, isFalse);
  });

  test('sinEmpezar: solo traslados sin recoger', () {
    expect(CalculoRutaCompartida.sinEmpezar(_t('A', estado: 'pendiente')), isTrue);
    expect(CalculoRutaCompartida.sinEmpezar(_t('A', estado: 'recibido_conductor')), isTrue);
    expect(CalculoRutaCompartida.sinEmpezar(_t('A', estado: 'en_transito')), isFalse);
    expect(CalculoRutaCompartida.sinEmpezar(_t('A', estado: 'finalizado')), isFalse);
  });

  test('sin nada que ubicar devuelve una ruta vacía', () async {
    final PropuestaRutaCompartida p = await calculo(const <String, (double, double)>{}).calcular(
      traslados: <TrasladoEntity>[_t('A')],
      nombre: (TrasladoEntity t) => t.id,
      capacidad: CapacidadVehiculo.porDefecto,
      dia: dia,
    );
    expect(p.ruta.paradas, isEmpty);
    expect(p.orden, isEmpty);
  });

  test('leerPunto entiende el point de Postgres', () {
    expect(ResolutorPuntosRuta.leerPunto('(-5.92,36.18)'), <double>[-5.92, 36.18]);
    expect(ResolutorPuntosRuta.leerPunto(null), isNull);
    expect(ResolutorPuntosRuta.leerPunto('basura'), isNull);
  });
}
