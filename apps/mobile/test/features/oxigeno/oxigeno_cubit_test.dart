import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_mobile/features/oxigeno/domain/repositories/oxigeno_repository.dart';
import 'package:ambutrack_mobile/features/oxigeno/presentation/cubit/oxigeno_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepo extends Mock implements OxigenoRepository {}

const BotellaOxigenoEntity _fija1 = BotellaOxigenoEntity(
  stockVehiculoId: 'sv1',
  productoId: 'p-fija',
  productoNombre: 'BOTELLA OXÍGENO FIJA',
  posicion: 1,
  nivelPct: 80,
);
const BotellaOxigenoEntity _fija2 = BotellaOxigenoEntity(
  stockVehiculoId: 'sv1',
  productoId: 'p-fija',
  productoNombre: 'BOTELLA OXÍGENO FIJA',
  posicion: 2,
);

void main() {
  setUpAll(() => registerFallbackValue(<LecturaOxigeno>[]));

  late _MockRepo repo;
  late OxigenoCubit cubit;

  setUp(() {
    repo = _MockRepo();
    cubit = OxigenoCubit(repo, vehiculoId: 'v1');
    when(() => repo.getBotellas('v1')).thenAnswer((_) async => <BotellaOxigenoEntity>[_fija1, _fija2]);
  });

  tearDown(() => cubit.close());

  test('entidad: clave, sin lectura y umbral bajo', () {
    expect(_fija1.clave, 'sv1#1');
    expect(_fija2.sinLectura, isTrue);
    expect(_fija2.bajo, isFalse, reason: 'sin lectura no se considera baja');
    expect(
      const BotellaOxigenoEntity(stockVehiculoId: 's', productoId: 'p', productoNombre: 'B', posicion: 1, nivelPct: 25).bajo,
      isTrue,
    );
  });

  test('fijarNivel redondea al paso de 5 y limita a 0-100', () async {
    await cubit.cargar();
    cubit.fijarNivel(_fija1, 42.4);
    expect(cubit.state.nivelDe(_fija1), 40);
    cubit.fijarNivel(_fija1, 43);
    expect(cubit.state.nivelDe(_fija1), 45);
    cubit.fijarNivel(_fija2, 130);
    expect(cubit.state.nivelDe(_fija2), 100);
    cubit.fijarNivel(_fija2, -3);
    expect(cubit.state.nivelDe(_fija2), 0);
  });

  test('nivelDe usa el último guardado si no se ha editado', () async {
    await cubit.cargar();
    expect(cubit.state.nivelDe(_fija1), 80);
    expect(cubit.state.nivelDe(_fija2), isNull);
  });

  test('guardar sin cambios no llama al repositorio', () async {
    await cubit.cargar();
    final GuardadoOxigeno g = await cubit.guardar();
    expect(g.error, isNotNull);
    verifyNever(() => repo.registrar(vehiculoId: any(named: 'vehiculoId'), lecturas: any(named: 'lecturas')));
  });

  test('guardar envía solo las botellas editadas, limpia y recarga', () async {
    const ResultadoLecturasOxigeno resultado = ResultadoLecturasOxigeno(
      lecturas: 1,
      umbral: 25,
      creadas: <LineaResultadoReposicion>[LineaResultadoReposicion(producto: 'BOTELLA OXÍGENO FIJA', cantidad: 1)],
    );
    when(
      () => repo.registrar(vehiculoId: 'v1', lecturas: any(named: 'lecturas')),
    ).thenAnswer((_) async => resultado);

    await cubit.cargar();
    cubit.fijarNivel(_fija2, 20);
    final GuardadoOxigeno g = await cubit.guardar();

    expect(g.resultado, resultado);
    expect(cubit.state.niveles, isEmpty);
    final List<LecturaOxigeno> enviadas =
        verify(() => repo.registrar(vehiculoId: 'v1', lecturas: captureAny(named: 'lecturas'))).captured.single
            as List<LecturaOxigeno>;
    expect(enviadas.single.toJson(), <String, dynamic>{'stock_vehiculo_id': 'sv1', 'posicion': 2, 'nivel_pct': 20});
    verify(() => repo.getBotellas('v1')).called(2);
  });

  test('si falla al guardar conserva los niveles editados', () async {
    when(
      () => repo.registrar(vehiculoId: 'v1', lecturas: any(named: 'lecturas')),
    ).thenThrow(const ReposicionException('Nivel no válido'));
    await cubit.cargar();
    cubit.fijarNivel(_fija1, 50);
    final GuardadoOxigeno g = await cubit.guardar();
    expect(g.error, isNotNull);
    expect(cubit.state.niveles, <String, int>{'sv1#1': 50});
  });
}
