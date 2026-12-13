import 'dart:io';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_mobile/features/checklist_ambulancia/domain/repositories/checklist_repository.dart';
import 'package:ambutrack_mobile/features/checklist_ambulancia/presentation/bloc/checklist_bloc.dart';
import 'package:ambutrack_mobile/features/checklist_ambulancia/presentation/bloc/checklist_event.dart';
import 'package:ambutrack_mobile/features/checklist_ambulancia/presentation/bloc/checklist_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepo extends Mock implements ChecklistRepository {}

final DateTime _ahora = DateTime(2026, 12, 3, 8);

ItemChecklistEntity _item(int orden, String nombre) => ItemChecklistEntity(
  id: 'i$orden',
  checklistId: '',
  categoria: CategoriaChecklist.values.first,
  itemNombre: nombre,
  resultado: ResultadoItem.presente,
  orden: orden,
  createdAt: _ahora,
);

void main() {
  late _MockRepo repo;
  late ChecklistBloc bloc;
  final TipoChecklist tipo = TipoChecklist.values.first;

  setUpAll(() {
    registerFallbackValue(TipoChecklist.values.first);
    registerFallbackValue(
      ChecklistVehiculoEntity(
        id: 'x',
        vehiculoId: 'v',
        realizadoPor: 'p',
        realizadoPorNombre: 'P',
        fechaRealizacion: _ahora,
        tipo: TipoChecklist.values.first,
        kilometraje: 0,
        items: const <ItemChecklistEntity>[],
        itemsPresentes: 0,
        itemsAusentes: 0,
        checklistCompleto: true,
        empresaId: 'e',
        createdAt: _ahora,
      ),
    );
  });

  setUp(() {
    repo = _MockRepo();
    when(
      () => repo.getPlantillaItems(any()),
    ).thenAnswer((_) async => <ItemChecklistEntity>[_item(1, 'Desfibrilador'), _item(2, 'Oxígeno')]);
    when(() => repo.getUltimoChecklist(any(), any())).thenAnswer((_) async => null);
    bloc = ChecklistBloc(repository: repo);
  });

  tearDown(() => bloc.close());

  Future<void> iniciar() async {
    bloc.add(ChecklistEvent.iniciarNuevoChecklist(vehiculoId: 'v1', tipo: tipo));
    await bloc.stream.firstWhere(
      (ChecklistState s) => s.maybeWhen(
        creandoChecklist:
            (String v, TipoChecklist t, List<ItemChecklistEntity> i, Map<int, ResultadoItem> r, Map<int, String> o) =>
                true,
        orElse: () => false,
      ),
    );
  }

  const ChecklistEvent guardar = ChecklistEvent.guardarChecklist(
    kilometraje: 1500,
    empresaId: 'e1',
    realizadoPor: 'p1',
    realizadoPorNombre: 'ANA LÓPEZ',
  );

  String? mensajeError(ChecklistState s) => s.maybeWhen(error: (String m, String? v) => m, orElse: () => null);

  Map<int, ResultadoItem>? resultadosActuales() => bloc.state.maybeWhen(
    creandoChecklist:
        (String v, TipoChecklist t, List<ItemChecklistEntity> i, Map<int, ResultadoItem> r, Map<int, String> o) => r,
    orElse: () => null,
  );

  test('un checklist nuevo arranca con todo en OK', () async {
    await iniciar();
    expect(resultadosActuales(), <int, ResultadoItem>{0: ResultadoItem.presente, 1: ResultadoItem.presente});
  });

  test('hereda los N/A del último checklist del mismo vehículo y tipo', () async {
    when(() => repo.getUltimoChecklist('v1', tipo)).thenAnswer(
      (_) async => ChecklistVehiculoEntity(
        id: 'anterior',
        vehiculoId: 'v1',
        realizadoPor: 'p',
        realizadoPorNombre: 'P',
        fechaRealizacion: _ahora,
        tipo: tipo,
        kilometraje: 1000,
        items: <ItemChecklistEntity>[
          _item(1, 'Desfibrilador'),
          ItemChecklistEntity(
            id: 'i2',
            checklistId: 'anterior',
            categoria: CategoriaChecklist.values.first,
            itemNombre: 'Oxígeno',
            resultado: ResultadoItem.noAplica,
            orden: 2,
            createdAt: _ahora,
          ),
        ],
        itemsPresentes: 1,
        itemsAusentes: 0,
        checklistCompleto: true,
        empresaId: 'e',
        createdAt: _ahora,
      ),
    );
    await iniciar();
    expect(resultadosActuales(), <int, ResultadoItem>{0: ResultadoItem.presente, 1: ResultadoItem.noAplica});
  });

  test('si no se puede leer el último checklist, todo arranca en OK', () async {
    when(() => repo.getUltimoChecklist(any(), any())).thenThrow(const SocketException('sin red'));
    await iniciar();
    expect(resultadosActuales(), <int, ResultadoItem>{0: ResultadoItem.presente, 1: ResultadoItem.presente});
  });

  test('un ítem ausente necesita observación', () async {
    await iniciar();
    bloc
      ..add(const ChecklistEvent.actualizarItem(index: 0, resultado: ResultadoItem.presente))
      ..add(const ChecklistEvent.actualizarItem(index: 1, resultado: ResultadoItem.ausente))
      ..add(guardar);

    final ChecklistState error = await bloc.stream.firstWhere((ChecklistState s) => mensajeError(s) != null);
    expect(mensajeError(error), contains('Describe qué falta'));
  });

  test('un ítem dañado necesita observación y cuenta como incidencia', () async {
    when(
      () => repo.crearChecklist(any()),
    ).thenAnswer((Invocation i) async => i.positionalArguments.first as ChecklistVehiculoEntity);
    await iniciar();
    bloc
      ..add(const ChecklistEvent.actualizarItem(index: 0, resultado: ResultadoItem.presente))
      ..add(const ChecklistEvent.actualizarItem(index: 1, resultado: ResultadoItem.danado, observaciones: 'Rota'))
      ..add(guardar);

    final ChecklistState s = await bloc.stream.firstWhere(
      (ChecklistState s) => s.maybeWhen(checklistGuardado: (ChecklistVehiculoEntity c) => true, orElse: () => false),
    );
    final ChecklistVehiculoEntity c = s.maybeWhen(
      checklistGuardado: (ChecklistVehiculoEntity c) => c,
      orElse: () => throw StateError(''),
    );
    expect(c.itemsAusentes, 1);
    expect(c.checklistCompleto, isFalse);
    expect(c.items[1].resultado, ResultadoItem.danado);
  });

  test('guarda con estadísticas correctas y el kilometraje', () async {
    when(
      () => repo.crearChecklist(any()),
    ).thenAnswer((Invocation i) async => i.positionalArguments.first as ChecklistVehiculoEntity);
    await iniciar();
    bloc
      ..add(const ChecklistEvent.actualizarItem(index: 0, resultado: ResultadoItem.presente))
      ..add(
        const ChecklistEvent.actualizarItem(index: 1, resultado: ResultadoItem.ausente, observaciones: 'Botella vacía'),
      )
      ..add(guardar);

    final ChecklistState s = await bloc.stream.firstWhere(
      (ChecklistState s) => s.maybeWhen(checklistGuardado: (ChecklistVehiculoEntity c) => true, orElse: () => false),
    );
    final ChecklistVehiculoEntity c = s.maybeWhen(
      checklistGuardado: (ChecklistVehiculoEntity c) => c,
      orElse: () => throw StateError(''),
    );
    expect(c.itemsPresentes, 1);
    expect(c.itemsAusentes, 1);
    expect(c.checklistCompleto, isFalse);
    expect(c.kilometraje, 1500);
    expect(c.items[1].observaciones, 'Botella vacía');
  });

  test('si falla el guardado avisa y conserva lo rellenado', () async {
    when(() => repo.crearChecklist(any())).thenThrow(const SocketException('sin red'));
    await iniciar();
    final List<ChecklistState> estados = <ChecklistState>[];
    final sub = bloc.stream.listen(estados.add);
    bloc
      ..add(const ChecklistEvent.actualizarItem(index: 0, resultado: ResultadoItem.presente))
      ..add(const ChecklistEvent.actualizarItem(index: 1, resultado: ResultadoItem.presente))
      ..add(guardar);
    await bloc.stream.firstWhere((ChecklistState s) => mensajeError(s) != null);
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();

    expect(resultadosActuales(), hasLength(2), reason: 'vuelve al borrador con los 2 ítems verificados');
  });
}
