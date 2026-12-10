import 'dart:async';
import 'dart:io';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_mobile/core/realtime/connection_manager.dart';
import 'package:ambutrack_mobile/features/servicios/domain/repositories/traslados_repository.dart';
import 'package:ambutrack_mobile/features/servicios/presentation/bloc/traslados_bloc.dart';
import 'package:ambutrack_mobile/features/servicios/presentation/bloc/traslados_event.dart';
import 'package:ambutrack_mobile/features/servicios/presentation/bloc/traslados_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MockRepo extends Mock implements TrasladosRepository {}

class _MockPacientes extends Mock implements PacienteDataSource {}

class _MockConnection extends Mock implements RealtimeConnectionManager {}

void main() {
  late _MockRepo repo;
  late StreamController<TrasladoEventoEntity> eventos;

  final DateTime hoy = DateTime.now();
  final TrasladoEntity t1 = TrasladoEntity(id: 't1', estado: 'recibido_conductor', idPersonalConductor: 'c1', fecha: hoy);
  final TrasladoEntity t2 = TrasladoEntity(id: 't2', estado: 'enviado', idPersonalConductor: 'c1', fecha: hoy);

  setUpAll(() {
    registerFallbackValue(EstadoTraslado.enOrigen);
    registerFallbackValue(const TrasladoEntity(id: 'fallback'));
  });

  setUp(() {
    repo = _MockRepo();
    eventos = StreamController<TrasladoEventoEntity>.broadcast();
    when(() => repo.getActivosByIdConductor('c1')).thenAnswer((_) async => <TrasladoEntity>[t1, t2]);
    when(() => repo.streamEventosConductor(any(), onEstadoCanal: any(named: 'onEstadoCanal')))
        .thenAnswer((_) => eventos.stream);
  });

  tearDown(() => eventos.close());

  TrasladosBloc crear() => TrasladosBloc(
        repo,
        pacienteDataSource: _MockPacientes(),
        connectionManager: _MockConnection(),
      );

  /// Arranca el bloc con la lista cargada y devuelve los estados posteriores
  Future<(TrasladosBloc, List<TrasladosState>)> cargado() async {
    final TrasladosBloc bloc = crear();
    bloc.add(const IniciarStreamEventos('c1'));
    await bloc.stream.firstWhere((TrasladosState s) => s is TrasladosLoaded);
    final List<TrasladosState> emitidos = <TrasladosState>[];
    bloc.stream.listen(emitidos.add);
    return (bloc, emitidos);
  }

  void stubCambio(Future<CambioEstadoResultado> Function() r) {
    when(() => repo.cambiarEstadoConCola(
          traslado: any(named: 'traslado'),
          nuevoEstado: any(named: 'nuevoEstado'),
          idUsuario: any(named: 'idUsuario'),
          ubicacion: any(named: 'ubicacion'),
          observaciones: any(named: 'observaciones'),
        )).thenAnswer((_) => r());
  }

  const CambiarEstadoTraslado evento = CambiarEstadoTraslado(
    idTraslado: 't1',
    nuevoEstado: EstadoTraslado.enOrigen,
    idUsuario: 'u1',
  );

  test('cambio de estado OK: Cambiando → Success → Loaded con el traslado actualizado', () async {
    final (TrasladosBloc bloc, List<TrasladosState> emitidos) = await cargado();
    final TrasladoEntity actualizado = t1.copyWith(estado: 'en_origen');
    stubCambio(() async => CambioEstadoResultado(traslado: actualizado, pendienteSincronizar: false));

    bloc.add(evento);
    await pumpEventQueue();

    expect(emitidos[0], isA<CambiandoEstadoTraslado>());
    expect(emitidos[1], isA<EstadoCambiadoSuccess>().having((s) => s.pendienteSincronizar, 'pendiente', isFalse));
    final TrasladosLoaded fin = emitidos[2] as TrasladosLoaded;
    expect(fin.getTrasladoById('t1')!.estado, 'en_origen');
    expect(fin.traslados, hasLength(2));
    // ✅ No hace un getById extra: usa el traslado que ya tenía en memoria
    verifyNever(() => repo.getById(any()));
    await bloc.close();
  });

  test('cambio guardado sin conexión: Success marca pendienteSincronizar', () async {
    final (TrasladosBloc bloc, List<TrasladosState> emitidos) = await cargado();
    stubCambio(() async => CambioEstadoResultado(traslado: t1.copyWith(estado: 'en_origen'), pendienteSincronizar: true));

    bloc.add(evento);
    await pumpEventQueue();

    expect(emitidos.whereType<EstadoCambiadoSuccess>().single.pendienteSincronizar, isTrue);
    await bloc.close();
  });

  test('cambio fallido: emite CambioEstadoFallido con mensaje claro y CONSERVA la lista', () async {
    final (TrasladosBloc bloc, List<TrasladosState> emitidos) = await cargado();
    stubCambio(() async => throw const PostgrestException(message: 'denied', code: '42501'));

    bloc.add(evento);
    await pumpEventQueue();

    final CambioEstadoFallido fallo = emitidos.whereType<CambioEstadoFallido>().single;
    expect(fallo.idTraslado, 't1');
    expect(fallo.mensaje, contains('permiso'));
    expect(fallo.mensaje, isNot(contains('PostgrestException')));
    expect(emitidos.last, isA<TrasladosLoaded>());
    expect((emitidos.last as TrasladosLoaded).traslados, hasLength(2));
    expect(emitidos.whereType<TrasladosError>(), isEmpty);
    await bloc.close();
  });

  test('refrescar sin red: avisa pero no borra la lista', () async {
    final (TrasladosBloc bloc, List<TrasladosState> emitidos) = await cargado();
    when(() => repo.getActivosByIdConductor('c1')).thenThrow(const SocketException('sin red'));

    bloc.add(const RefrescarTraslados());
    await pumpEventQueue();

    expect(emitidos.first, isA<TrasladosAviso>());
    expect(emitidos.last, isA<TrasladosLoaded>());
    await bloc.close();
  });

  test('error en el stream Realtime: no lanza emit fuera del handler', () async {
    final (TrasladosBloc bloc, List<TrasladosState> emitidos) = await cargado();

    eventos.addError(Exception('canal caído'));
    await pumpEventQueue();

    expect(emitidos, isEmpty);
    expect(bloc.state, isA<TrasladosLoaded>());
    await bloc.close();
  });

  test('Realtime: desasignado elimina el traslado de la lista', () async {
    final (TrasladosBloc bloc, List<TrasladosState> emitidos) = await cargado();

    eventos.add(TrasladoEventoEntity(
      id: 'e1',
      trasladoId: 't2',
      eventType: EventoTrasladoType.unassigned,
      timestamp: hoy,
      conductorId: 'c1',
    ));
    await pumpEventQueue();

    expect(emitidos.first, isA<TrasladoDesasignado>());
    expect((emitidos.last as TrasladosLoaded).getTrasladoById('t2'), isNull);
    await bloc.close();
  });

  test('carga inicial fallida sin datos: TrasladosError con mensaje traducido', () async {
    when(() => repo.getActivosByIdConductor('c1')).thenThrow(const SocketException('sin red'));
    final TrasladosBloc bloc = crear();

    bloc.add(const IniciarStreamEventos('c1'));
    final TrasladosState s = await bloc.stream.firstWhere((TrasladosState s) => s is TrasladosError);

    expect((s as TrasladosError).message, contains('No hay conexión'));
    await bloc.close();
  });

  test('detalle abierto sin red con traslado inicial: lo muestra y solo avisa', () async {
    when(() => repo.getById('t1')).thenThrow(const SocketException('sin red'));
    final TrasladosBloc bloc = crear();
    final List<TrasladosState> emitidos = <TrasladosState>[];
    bloc.stream.listen(emitidos.add);

    bloc.add(CargarTraslado('t1', inicial: t1));
    await pumpEventQueue();

    expect(emitidos.first, isA<TrasladosLoaded>().having((s) => s.trasladoSeleccionado, 'seleccionado', t1));
    expect(emitidos.whereType<TrasladosAviso>(), hasLength(1));
    expect(emitidos.whereType<TrasladosError>(), isEmpty);
    expect((bloc.state as TrasladosLoaded).trasladoSeleccionado, t1);
    await bloc.close();
  });
}
