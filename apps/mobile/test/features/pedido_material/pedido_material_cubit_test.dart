import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_mobile/features/pedido_material/domain/repositories/pedido_material_repository.dart';
import 'package:ambutrack_mobile/features/pedido_material/presentation/cubit/pedido_material_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepo extends Mock implements PedidoMaterialRepository {}

StockVehiculoEntity _linea(
  String productoId,
  String nombre, {
  int actual = 1,
  int? minima,
  bool excluido = false,
  String? estadoCaducidad,
  String? tipoItem,
}) => StockVehiculoEntity(
  id: 'sv-$productoId-$actual',
  vehiculoId: 'v1',
  productoId: productoId,
  productoNombre: nombre,
  cantidadActual: actual,
  cantidadMinima: minima,
  excluido: excluido,
  estadoCaducidad: estadoCaducidad,
  tipoItem: tipoItem,
  matricula: '1234ABC',
  updatedAt: DateTime(2026, 12, 10),
);

void main() {
  setUpAll(() => registerFallbackValue(<LineaPedidoReposicion>[]));

  group('agruparDotacion', () {
    test('suma líneas del mismo producto, quita excluidos y documentos, y ordena faltas primero', () {
      final List<ProductoDotacion> r = agruparDotacion(<StockVehiculoEntity>[
        _linea('a', 'Apósitos', actual: 5, minima: 5),
        _linea('b', 'Bata', actual: 1, minima: 2),
        _linea('b', 'Bata', actual: 0, minima: 1),
        _linea('c', 'Collarín', excluido: true),
        _linea('d', 'Ficha técnica', tipoItem: 'documento'),
        _linea('e', 'Adrenalina', actual: 2, minima: 2, estadoCaducidad: 'caducado'),
      ]);

      expect(r.map((ProductoDotacion p) => p.productoId), <String>['e', 'b', 'a']);
      final ProductoDotacion bata = r.firstWhere((ProductoDotacion p) => p.productoId == 'b');
      expect(bata.actual, 1);
      expect(bata.minima, 3);
      expect(bata.faltan, 2);
      expect(r.first.causaSugerida, CausaReposicion.caducidad);
      expect(bata.causaSugerida, CausaReposicion.falta);
    });
  });

  group('PedidoMaterialCubit', () {
    late _MockRepo repo;
    late PedidoMaterialCubit cubit;

    setUp(() {
      repo = _MockRepo();
      cubit = PedidoMaterialCubit(repo, vehiculoId: 'v1');
    });

    tearDown(() => cubit.close());

    test('cargar rellena la dotación y la matrícula', () async {
      when(() => repo.getDotacion('v1')).thenAnswer((_) async => <StockVehiculoEntity>[_linea('a', 'Gasas')]);
      await cubit.cargar();
      expect(cubit.state.cargando, isFalse);
      expect(cubit.state.matricula, '1234ABC');
      expect(cubit.state.dotacion.single.nombre, 'GASAS');
    });

    test('fijarCantidad añade, actualiza, limita y quita líneas', () {
      cubit.fijarCantidad(productoId: 'a', nombre: 'gasas', cantidad: 2, causa: CausaReposicion.caducidad);
      expect(cubit.state.cantidadDe('a'), 2);
      expect(cubit.state.lineas['a']!.productoNombre, 'GASAS');

      cubit.fijarCantidad(productoId: 'a', nombre: 'gasas', cantidad: 5000);
      expect(cubit.state.cantidadDe('a'), PedidoMaterialCubit.maxUnidades);
      expect(cubit.state.lineas['a']!.causa, CausaReposicion.caducidad, reason: 'conserva la causa');

      cubit.cambiarCausa('a', CausaReposicion.deterioro);
      expect(cubit.state.lineas['a']!.causa, CausaReposicion.deterioro);

      cubit.fijarCantidad(productoId: 'a', nombre: 'gasas', cantidad: 0);
      expect(cubit.state.totalLineas, 0);
    });

    test('buscar filtra dotación sin distinguir mayúsculas', () async {
      when(() => repo.getDotacion('v1')).thenAnswer(
        (_) async => <StockVehiculoEntity>[_linea('a', 'Gasas'), _linea('b', 'Suero')],
      );
      await cubit.cargar();
      cubit.buscar(' sue ');
      expect(cubit.state.dotacionFiltrada.single.productoId, 'b');
    });

    test('enviar sin líneas devuelve error y no llama al repositorio', () async {
      final EnvioPedido r = await cubit.enviar();
      expect(r.resultado, isNull);
      expect(r.error, isNotNull);
      verifyNever(
        () => repo.enviarPedido(vehiculoId: any(named: 'vehiculoId'), lineas: any(named: 'lineas')),
      );
    });

    test('enviar manda las líneas y vacía el pedido', () async {
      const ResultadoPedidoReposicion resultado = ResultadoPedidoReposicion(
        pedidoId: 'p1',
        creadas: <LineaResultadoReposicion>[LineaResultadoReposicion(producto: 'GASAS', cantidad: 3, solicitudId: 's1')],
      );
      when(
        () => repo.enviarPedido(
          vehiculoId: 'v1',
          lineas: any(named: 'lineas'),
          observaciones: 'fin de turno',
        ),
      ).thenAnswer((_) async => resultado);

      cubit.fijarCantidad(productoId: 'a', nombre: 'Gasas', cantidad: 3);
      final EnvioPedido r = await cubit.enviar(observaciones: 'fin de turno');

      expect(r.resultado, resultado);
      expect(cubit.state.totalLineas, 0);
      expect(cubit.state.enviando, isFalse);
      final List<LineaPedidoReposicion> enviadas =
          verify(
                () => repo.enviarPedido(
                  vehiculoId: 'v1',
                  lineas: captureAny(named: 'lineas'),
                  observaciones: 'fin de turno',
                ),
              ).captured.single
              as List<LineaPedidoReposicion>;
      expect(enviadas.single.toJson(), <String, dynamic>{'producto_id': 'a', 'cantidad': 3, 'causa': 'falta'});
    });

    test('si falla el envío conserva las líneas', () async {
      when(
        () => repo.enviarPedido(vehiculoId: 'v1', lineas: any(named: 'lineas'), observaciones: any(named: 'observaciones')),
      ).thenThrow(const ReposicionException('Producto no válido'));
      cubit.fijarCantidad(productoId: 'a', nombre: 'Gasas', cantidad: 1);
      final EnvioPedido r = await cubit.enviar();
      expect(r.error, isNotNull);
      expect(cubit.state.totalLineas, 1);
    });
  });
}
