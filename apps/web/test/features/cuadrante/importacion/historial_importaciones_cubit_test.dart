import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/domain/repositories/importacion_cuadrante_repository.dart';
import 'package:ambutrack_web/features/cuadrante/importacion/presentation/cubit/historial_importaciones_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

ImportacionCuadranteEntity _imp(String id, int mes, {bool aplicada = true}) => ImportacionCuadranteEntity(
  id: id,
  anio: 2027,
  mes: mes,
  estado: aplicada ? EstadoImportacionCuadrante.aplicada : EstadoImportacionCuadrante.deshecha,
  createdAt: DateTime(2026, 12, 14),
);

/// Simula la BD: deshacer marca la importación como deshecha
class _RepositorioFalso implements ImportacionCuadranteRepository {
  _RepositorioFalso(this.lista);

  List<ImportacionCuadranteEntity> lista;
  final List<String> deshechas = <String>[];
  final List<String> eliminadas = <String>[];
  Exception? errorDeshacer;

  @override
  Future<List<ImportacionCuadranteEntity>> getHistorial() async => lista;

  @override
  Future<void> deshacer(String importacionId) async {
    final Exception? error = errorDeshacer;
    if (error != null) {
      throw error;
    }
    deshechas.add(importacionId);
    lista = <ImportacionCuadranteEntity>[
      for (final ImportacionCuadranteEntity i in lista)
        if (i.id == importacionId) _imp(i.id, i.mes, aplicada: false) else i,
    ];
  }

  @override
  Future<void> eliminar(String importacionId) async {
    eliminadas.add(importacionId);
    lista = <ImportacionCuadranteEntity>[
      for (final ImportacionCuadranteEntity i in lista)
        if (i.id != importacionId) i,
    ];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

void main() {
  late _RepositorioFalso repo;
  late HistorialImportacionesCubit cubit;

  setUp(() async {
    // De la más reciente a la más antigua: dos de enero y una de febrero
    repo = _RepositorioFalso(<ImportacionCuadranteEntity>[_imp('ene-2', 1), _imp('feb-1', 2), _imp('ene-1', 1)]);
    cubit = HistorialImportacionesCubit(repo);
    await cubit.cargar();
  });

  tearDown(() => cubit.close());

  test('solo se puede deshacer la última aplicada de cada mes', () {
    expect(cubit.state.cargando, isFalse);
    expect(cubit.state.importaciones, hasLength(3));
    expect(cubit.state.deshacibles, <String>{'ene-2', 'feb-1'});
  });

  test('deshacer recarga la lista y libera la anterior del mismo mes', () async {
    await cubit.deshacer(repo.lista.first);
    expect(repo.deshechas, <String>['ene-2']);
    expect(cubit.state.huboCambios, isTrue);
    expect(cubit.state.deshaciendoId, isNull);
    expect(cubit.state.deshacibles, <String>{'ene-1', 'feb-1'});
  });

  test('no deja deshacer una importación que no es la última del mes', () async {
    await cubit.deshacer(repo.lista.last);
    expect(repo.deshechas, isEmpty);
  });

  test('un error de la BD se muestra y no marca cambios', () async {
    repo.errorDeshacer = const ImportacionCuadranteException('Hay una importación posterior del mismo mes');
    await cubit.deshacer(repo.lista.first);
    expect(cubit.state.error, contains('posterior'));
    expect(cubit.state.huboCambios, isFalse);
    expect(cubit.state.deshaciendoId, isNull);
  });

  test('borrar una deshecha la quita del historial', () async {
    await cubit.deshacer(repo.lista.first);
    final ImportacionCuadranteEntity deshecha = cubit.state.importaciones.first;
    await cubit.eliminar(deshecha);
    expect(repo.eliminadas, <String>['ene-2']);
    expect(cubit.state.importaciones.map((ImportacionCuadranteEntity i) => i.id), <String>['feb-1', 'ene-1']);
    expect(cubit.state.eliminandoId, isNull);
  });

  test('no deja borrar una importación aplicada', () async {
    await cubit.eliminar(repo.lista.first);
    expect(repo.eliminadas, isEmpty);
    expect(cubit.state.importaciones, hasLength(3));
  });
}
