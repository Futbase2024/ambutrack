import 'dart:io';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_mobile/core/services/cola_offline_service.dart';
import 'package:ambutrack_mobile/features/servicios/data/repositories/cambios_estado_offline.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../helpers/hive_temporal.dart';

class _MockDataSource extends Mock implements TrasladoDataSource {}

void main() {
  late Directory dir;
  late ColaOfflineService cola;
  late _MockDataSource ds;
  late CambiosEstadoOffline offline;

  const TrasladoEntity traslado = TrasladoEntity(id: 't1', estado: 'recibido_conductor');
  final UbicacionEntity ubicacion = UbicacionEntity(latitud: 37.38, longitud: -5.98, timestamp: DateTime(2026, 11, 26));

  setUpAll(() => registerFallbackValue(EstadoTraslado.enOrigen));

  setUp(() async {
    dir = await iniciarHiveTemporal();
    cola = ColaOfflineService();
    await cola.init();
    ds = _MockDataSource();
    offline = CambiosEstadoOffline(dataSource: ds, cola: cola, esperaReintento: Duration.zero);
  });

  tearDown(() => cerrarHiveTemporal(dir));

  void stubCambiarEstado(Future<TrasladoEntity> Function(Invocation i) respuesta) {
    when(() => ds.cambiarEstado(
          idTraslado: any(named: 'idTraslado'),
          nuevoEstado: any(named: 'nuevoEstado'),
          idUsuario: any(named: 'idUsuario'),
          ubicacion: any(named: 'ubicacion'),
          observaciones: any(named: 'observaciones'),
          fechaCambio: any(named: 'fechaCambio'),
        )).thenAnswer(respuesta);
  }

  Future<CambioEstadoResultadoTest> cambiar(EstadoTraslado estado) async {
    final r = await offline.cambiarEstado(traslado: traslado, nuevoEstado: estado, idUsuario: 'u1', ubicacion: ubicacion);
    return CambioEstadoResultadoTest(r.traslado, r.pendienteSincronizar);
  }

  test('con red: envía al servidor y no encola', () async {
    stubCambiarEstado((_) async => traslado.copyWith(estado: 'en_origen'));

    final CambioEstadoResultadoTest r = await cambiar(EstadoTraslado.enOrigen);

    expect(r.pendiente, isFalse);
    expect(r.traslado.estado, 'en_origen');
    expect(cola.total, 0);
  });

  test('sin red: encola con la hora real y aplica el cambio en local', () async {
    stubCambiarEstado((_) async => throw const SocketException('sin red'));

    final DateTime antes = DateTime.now();
    final CambioEstadoResultadoTest r = await cambiar(EstadoTraslado.enOrigen);

    expect(r.pendiente, isTrue);
    expect(r.traslado.estado, 'en_origen');
    expect(r.traslado.fechaEnOrigen, isNotNull);
    expect(cola.total, 1);
    final OperacionPendiente op = cola.pendientes.single;
    expect(op.clave, 't1');
    expect(op.payload['estado'], 'en_origen');
    expect(DateTime.parse(op.payload['fecha_cambio'] as String).isBefore(antes), isFalse);
    expect(op.payload['ubicacion'], isNotNull);
  });

  test('fallo de red puntual: reintenta al momento con la misma hora y no encola', () async {
    final List<DateTime> fechas = <DateTime>[];
    stubCambiarEstado((Invocation i) async {
      fechas.add(i.namedArguments[#fechaCambio] as DateTime);
      if (fechas.length == 1) {
        throw Exception('ClientException: Connection closed before full header was received');
      }
      return traslado.copyWith(estado: 'en_origen');
    });

    final CambioEstadoResultadoTest r = await cambiar(EstadoTraslado.enOrigen);

    expect(r.pendiente, isFalse);
    expect(r.traslado.estado, 'en_origen');
    expect(cola.total, 0);
    expect(fechas, hasLength(2));
    expect(fechas.last, fechas.first);
  });

  test('error de servidor (no de red): se propaga y no encola', () async {
    stubCambiarEstado((_) async => throw const PostgrestException(message: 'denied', code: '42501'));

    await expectLater(cambiar(EstadoTraslado.enOrigen), throwsA(isA<PostgrestException>()));
    expect(cola.total, 0);
  });

  test('con pendientes del mismo traslado, el siguiente cambio se encola para mantener el orden', () async {
    stubCambiarEstado((_) async => throw const SocketException('sin red'));
    await cambiar(EstadoTraslado.enOrigen);

    // Vuelve la red, pero hay un cambio anterior sin enviar
    stubCambiarEstado((_) async => traslado);
    final CambioEstadoResultadoTest r = await cambiar(EstadoTraslado.saliendoOrigen);

    expect(r.pendiente, isTrue);
    expect(cola.total, 2);
    verifyNever(() => ds.cambiarEstado(
          idTraslado: any(named: 'idTraslado'),
          nuevoEstado: EstadoTraslado.saliendoOrigen,
          idUsuario: any(named: 'idUsuario'),
          ubicacion: any(named: 'ubicacion'),
          observaciones: any(named: 'observaciones'),
          fechaCambio: any(named: 'fechaCambio'),
        ));
  });

  test('sincronizar envía en orden FIFO con la hora original y vacía la cola', () async {
    stubCambiarEstado((_) async => throw const SocketException('sin red'));
    await cambiar(EstadoTraslado.enOrigen);
    await cambiar(EstadoTraslado.saliendoOrigen);
    final List<String> fechasOriginales =
        cola.pendientes.map((OperacionPendiente o) => o.payload['fecha_cambio'] as String).toList();

    final List<(EstadoTraslado, DateTime)> enviados = <(EstadoTraslado, DateTime)>[];
    stubCambiarEstado((Invocation i) async {
      enviados.add((i.namedArguments[#nuevoEstado] as EstadoTraslado, i.namedArguments[#fechaCambio] as DateTime));
      return traslado;
    });

    final int n = await offline.sincronizar();

    expect(n, 2);
    expect(cola.total, 0);
    expect(enviados.map(((EstadoTraslado, DateTime) e) => e.$1), <EstadoTraslado>[
      EstadoTraslado.enOrigen,
      EstadoTraslado.saliendoOrigen,
    ]);
    expect(enviados.map(((EstadoTraslado, DateTime) e) => e.$2.toIso8601String()), fechasOriginales);
  });

  test('sincronizar se detiene sin red y conserva la cola', () async {
    stubCambiarEstado((_) async => throw const SocketException('sin red'));
    await cambiar(EstadoTraslado.enOrigen);

    final int n = await offline.sincronizar();

    expect(n, 0);
    expect(cola.total, 1);
  });

  test('error permanente: descarta la operación tras ${CambiosEstadoOffline.maxIntentos} intentos', () async {
    stubCambiarEstado((_) async => throw const SocketException('sin red'));
    await cambiar(EstadoTraslado.enOrigen);
    stubCambiarEstado((_) async => throw const PostgrestException(message: 'x', code: 'PGRST116'));

    for (int i = 0; i < CambiosEstadoOffline.maxIntentos - 1; i++) {
      await offline.sincronizar();
      expect(cola.total, 1, reason: 'intento ${i + 1}: aún se conserva');
    }
    await offline.sincronizar();
    expect(cola.total, 0);
  });

  test('aplicarEnLocal actualiza el estado y la crona correspondiente', () {
    final DateTime f = DateTime(2026, 11, 26, 10, 30);
    final TrasladoEntity t = CambiosEstadoOffline.aplicarEnLocal(traslado, EstadoTraslado.finalizado, f);
    expect(t.estado, 'finalizado');
    expect(t.fechaFinalizado, f);
    expect(t.updatedAt, f);
  });
}

/// Copia simple del resultado para las aserciones
class CambioEstadoResultadoTest {
  CambioEstadoResultadoTest(this.traslado, this.pendiente);

  final TrasladoEntity traslado;
  final bool pendiente;
}
