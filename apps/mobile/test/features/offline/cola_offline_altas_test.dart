import 'dart:io';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_mobile/core/services/cola_offline_service.dart';
import 'package:ambutrack_mobile/core/services/sincronizacion_offline_service.dart';
import 'package:ambutrack_mobile/features/checklist_ambulancia/data/repositories/checklist_repository_impl.dart';
import 'package:ambutrack_mobile/features/registro_horario/data/repositories/registro_horario_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../helpers/hive_temporal.dart';

class _MockDataSource extends Mock implements RegistroHorarioDataSource {}

RegistroHorarioEntity _fichaje(String id, String tipo, DateTime hora) => RegistroHorarioEntity(
      id: id,
      personalId: 'p1',
      tipo: tipo,
      fechaHora: hora,
      latitud: 37.38,
      longitud: -5.98,
      createdAt: hora,
      updatedAt: hora,
    );

void main() {
  late Directory dir;
  late ColaOfflineService cola;
  late SincronizacionOfflineService sync;
  late _MockDataSource ds;
  late RegistroHorarioRepositoryImpl repo;

  final DateTime ocho = DateTime(2026, 12, 3, 8);
  final DateTime quince = DateTime(2026, 12, 3, 15);
  const String id1 = '11111111-1111-4111-8111-111111111111';
  const String id2 = '22222222-2222-4222-8222-222222222222';

  void stubAlta(String tipo, Future<RegistroHorarioEntity> Function(Invocation i) respuesta) {
    final Future<RegistroHorarioEntity> Function() llamada = tipo == 'entrada'
        ? () => ds.registrarEntrada(
              personalId: any(named: 'personalId'),
              id: any(named: 'id'),
              fechaHora: any(named: 'fechaHora'),
              nombrePersonal: any(named: 'nombrePersonal'),
              ubicacion: any(named: 'ubicacion'),
              latitud: any(named: 'latitud'),
              longitud: any(named: 'longitud'),
              precisionGps: any(named: 'precisionGps'),
              vehiculoId: any(named: 'vehiculoId'),
              vehiculoMatricula: any(named: 'vehiculoMatricula'),
              notas: any(named: 'notas'),
            )
        : () => ds.registrarSalida(
              personalId: any(named: 'personalId'),
              id: any(named: 'id'),
              fechaHora: any(named: 'fechaHora'),
              nombrePersonal: any(named: 'nombrePersonal'),
              ubicacion: any(named: 'ubicacion'),
              latitud: any(named: 'latitud'),
              longitud: any(named: 'longitud'),
              precisionGps: any(named: 'precisionGps'),
              vehiculoId: any(named: 'vehiculoId'),
              vehiculoMatricula: any(named: 'vehiculoMatricula'),
              notas: any(named: 'notas'),
            );
    when(llamada).thenAnswer(respuesta);
  }

  /// Devuelve lo que se mandó (id y hora incluidos)
  Future<RegistroHorarioEntity> eco(Invocation i) async => _fichaje(
        i.namedArguments[#id] as String,
        i.memberName == #registrarEntrada ? 'entrada' : 'salida',
        i.namedArguments[#fechaHora] as DateTime,
      );

  setUpAll(() => registerFallbackValue(DateTime(2026)));

  setUp(() async {
    dir = await iniciarHiveTemporal();
    cola = ColaOfflineService();
    await cola.init();
    sync = SincronizacionOfflineService(cola: cola);
    ds = _MockDataSource();
    repo = RegistroHorarioRepositoryImpl(offline: sync, dataSource: ds);
  });

  tearDown(() => cerrarHiveTemporal(dir));

  test('con red se envía con su id y su hora, sin pasar por la cola', () async {
    stubAlta('entrada', eco);
    final RegistroHorarioEntity r = await repo.crear(_fichaje(id1, 'entrada', ocho));

    expect(r.id, id1);
    expect(r.fechaHora, ocho);
    expect(cola.total, 0);
  });

  test('sin red se guarda en la cola y el último fichaje sale de ella', () async {
    stubAlta('salida', (_) async => throw const SocketException('sin red'));
    when(() => ds.getUltimoRegistro('p1')).thenThrow(const SocketException('sin red'));

    final RegistroHorarioEntity r = await repo.crear(_fichaje(id1, 'salida', quince));

    expect(r.id, id1);
    expect(repo.pendientesDeEnvio('p1'), 1);
    final RegistroHorarioEntity? ultimo = await repo.obtenerUltimo('p1');
    expect(ultimo?.id, id1);
    expect(ultimo?.tipo, 'salida');
  });

  test('con fichajes en cola, el siguiente también va a la cola (orden)', () async {
    stubAlta('entrada', (_) async => throw const SocketException('sin red'));
    await repo.crear(_fichaje(id1, 'entrada', ocho));
    stubAlta('salida', eco);

    await repo.crear(_fichaje(id2, 'salida', quince));

    expect(repo.pendientesDeEnvio('p1'), 2);
    verifyNever(() => ds.registrarSalida(
          personalId: any(named: 'personalId'),
          id: any(named: 'id'),
          fechaHora: any(named: 'fechaHora'),
          nombrePersonal: any(named: 'nombrePersonal'),
          ubicacion: any(named: 'ubicacion'),
          latitud: any(named: 'latitud'),
          longitud: any(named: 'longitud'),
          precisionGps: any(named: 'precisionGps'),
          vehiculoId: any(named: 'vehiculoId'),
          vehiculoMatricula: any(named: 'vehiculoMatricula'),
          notas: any(named: 'notas'),
        ));
  });

  test('al volver la red se envía con la hora real y sale de la cola', () async {
    stubAlta('salida', (_) async => throw const SocketException('sin red'));
    await repo.crear(_fichaje(id1, 'salida', quince));

    DateTime? horaEnviada;
    stubAlta('salida', (Invocation i) {
      horaEnviada = i.namedArguments[#fechaHora] as DateTime;
      return eco(i);
    });
    expect(await sync.sincronizarAhora(), 1);
    expect(horaEnviada, quince);
    expect(cola.total, 0);
  });

  test('si el servidor ya lo tenía (23505) se da por enviado', () async {
    stubAlta('entrada', (_) async => throw const SocketException('sin red'));
    await repo.crear(_fichaje(id1, 'entrada', ocho));
    stubAlta('entrada', (_) async => throw const PostgrestException(message: 'duplicate key', code: '23505'));

    expect(await sync.sincronizarAhora(), 1);
    expect(cola.total, 0);
  });

  test('un error que no es de red no se encola', () async {
    stubAlta('entrada', (_) async => throw const PostgrestException(message: 'denegado', code: '42501'));

    await expectLater(repo.crear(_fichaje(id1, 'entrada', ocho)), throwsA(isA<PostgrestException>()));
    expect(cola.total, 0);
  });

  test('checklist: el JSON de la cola conserva id, datos e ítems', () {
    final DateTime ahora = DateTime(2026, 12, 3, 9);
    final ChecklistVehiculoEntity c = ChecklistVehiculoEntity(
      id: id1,
      vehiculoId: 'v1',
      realizadoPor: 'p1',
      realizadoPorNombre: 'ANA',
      fechaRealizacion: ahora,
      tipo: TipoChecklist.values.first,
      kilometraje: 1234,
      items: <ItemChecklistEntity>[
        ItemChecklistEntity(
          id: id2,
          checklistId: id1,
          categoria: CategoriaChecklist.values.first,
          itemNombre: 'Desfibrilador',
          resultado: ResultadoItem.values.first,
          orden: 1,
          createdAt: ahora,
        ),
      ],
      itemsPresentes: 1,
      itemsAusentes: 0,
      checklistCompleto: true,
      empresaId: 'e1',
      createdAt: ahora,
    );

    final ChecklistVehiculoEntity vuelta = ChecklistRepositoryImpl.desdePayload(ChecklistRepositoryImpl.aPayload(c));

    expect(vuelta.id, id1);
    expect(vuelta.kilometraje, 1234);
    expect(vuelta.items.single.itemNombre, 'Desfibrilador');
    expect(vuelta.items.single.resultado, ResultadoItem.values.first);
  });
}
