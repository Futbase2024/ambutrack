import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_mobile/features/consumo_material/domain/repositories/consumo_material_repository.dart';
import 'package:ambutrack_mobile/features/consumo_material/presentation/cubit/consumo_material_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepo extends Mock implements ConsumoMaterialRepository {}

StockVehiculoEntity _linea(String id, String nombre, {bool excluido = false}) => StockVehiculoEntity(
  id: id,
  vehiculoId: 'v1',
  productoId: 'p-$id',
  cantidadActual: 4,
  productoNombre: nombre,
  excluido: excluido,
  updatedAt: DateTime(2026, 12, 11),
);

void main() {
  setUpAll(() => registerFallbackValue(<LineaConsumoServicio>[]));

  late _MockRepo repo;
  late ConsumoMaterialCubit cubit;

  setUp(() {
    repo = _MockRepo();
    cubit = ConsumoMaterialCubit(repo, trasladoId: 't1', vehiculoId: 'v1');
    when(() => repo.getDotacion('v1')).thenAnswer(
      (_) async => <StockVehiculoEntity>[
        _linea('b', 'MANTA'),
        _linea('a', 'GASAS'),
        _linea('x', 'EXCLUIDO', excluido: true),
      ],
    );
    when(() => repo.getConsumo('t1')).thenAnswer((_) async => <ConsumoMaterialEntity>[]);
  });

  tearDown(() => cubit.close());

  test('carga la dotación sin excluidos, ordenada, y filtra por búsqueda', () async {
    await cubit.cargar();
    expect(cubit.state.dotacion.map((StockVehiculoEntity s) => s.id), <String>['a', 'b']);
    cubit.buscar('man');
    expect(cubit.state.visibles.single.id, 'b');
  });

  test('fijarCantidad añade, limita a 999 y quita con 0', () async {
    await cubit.cargar();
    cubit.fijarCantidad('a', 2);
    cubit.fijarCantidad('b', 5000);
    expect(cubit.state.cantidades, <String, int>{'a': 2, 'b': 999});
    cubit.fijarCantidad('a', 0);
    expect(cubit.state.cantidades, <String, int>{'b': 999});
  });

  test('guardar sin material no llama al repositorio', () async {
    await cubit.cargar();
    final GuardadoConsumo g = await cubit.guardar();
    expect(g.error, isNotNull);
    verifyNever(
      () => repo.registrar(
        trasladoId: any(named: 'trasladoId'),
        lineas: any(named: 'lineas'),
        pedirReposicion: any(named: 'pedirReposicion'),
      ),
    );
  });

  test('guardar envía las líneas y la opción de reposición, limpia y recarga', () async {
    const ResultadoConsumoServicio r = ResultadoConsumoServicio(
      consumos: <LineaConsumoResultado>[LineaConsumoResultado(producto: 'GASAS', cantidad: 2)],
    );
    when(
      () => repo.registrar(
        trasladoId: 't1',
        lineas: any(named: 'lineas'),
        pedirReposicion: false,
        observaciones: any(named: 'observaciones'),
      ),
    ).thenAnswer((_) async => r);

    await cubit.cargar();
    cubit
      ..fijarCantidad('a', 2)
      ..alternarReposicion();
    final GuardadoConsumo g = await cubit.guardar();

    expect(g.resultado, r);
    expect(cubit.state.cantidades, isEmpty);
    final List<LineaConsumoServicio> enviadas =
        verify(
              () => repo.registrar(
                trasladoId: 't1',
                lineas: captureAny(named: 'lineas'),
                pedirReposicion: false,
                observaciones: any(named: 'observaciones'),
              ),
            ).captured.single
            as List<LineaConsumoServicio>;
    expect(enviadas.single.toJson(), <String, dynamic>{'stock_vehiculo_id': 'a', 'cantidad': 2});
    verify(() => repo.getDotacion('v1')).called(2);
  });

  test('si falla al guardar conserva lo marcado', () async {
    when(
      () => repo.registrar(
        trasladoId: 't1',
        lineas: any(named: 'lineas'),
        pedirReposicion: true,
        observaciones: any(named: 'observaciones'),
      ),
    ).thenThrow(const ReposicionException('Permiso denegado'));
    await cubit.cargar();
    cubit.fijarCantidad('b', 1);
    final GuardadoConsumo g = await cubit.guardar();
    expect(g.error, 'Permiso denegado');
    expect(cubit.state.cantidades, <String, int>{'b': 1});
  });
}
