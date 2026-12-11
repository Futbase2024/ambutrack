import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_mobile/features/encuesta_satisfaccion/domain/repositories/encuesta_satisfaccion_repository.dart';
import 'package:ambutrack_mobile/features/encuesta_satisfaccion/presentation/cubit/encuesta_satisfaccion_cubit.dart';
import 'package:ambutrack_mobile/features/encuesta_satisfaccion/presentation/cubit/encuesta_traslado_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepo extends Mock implements EncuestaSatisfaccionRepository {}

EncuestaSatisfaccionEntity _encuesta({bool rechazada = false}) => EncuestaSatisfaccionEntity(
  id: 'e1',
  trasladoId: 't1',
  fechaServicio: DateTime(2026, 12, 11),
  rechazada: rechazada,
  valoracionGlobal: rechazada ? null : 4,
  recomendacion: rechazada ? null : 9,
);

void main() {
  setUpAll(() => registerFallbackValue(const NuevaEncuestaSatisfaccion.rechazada('x')));

  late _MockRepo repo;

  setUp(() => repo = _MockRepo());

  group('EncuestaSatisfaccionCubit', () {
    late EncuestaSatisfaccionCubit cubit;

    setUp(() => cubit = EncuestaSatisfaccionCubit(repo, trasladoId: 't1'));
    tearDown(() => cubit.close());

    void contestarTodo() {
      for (final AspectoEncuesta a in AspectoEncuesta.values) {
        cubit.puntuar(a, 4);
      }
      cubit.fijarRecomendacion(9);
    }

    test('ignora puntuaciones fuera de rango y cuenta las pendientes', () {
      cubit
        ..puntuar(AspectoEncuesta.trato, 6)
        ..puntuar(AspectoEncuesta.trato, 0)
        ..fijarRecomendacion(11);
      expect(cubit.state.pendientes, AspectoEncuesta.values.length + 1);
      cubit
        ..puntuar(AspectoEncuesta.trato, 5)
        ..fijarRecomendacion(0);
      expect(cubit.state.puntuacion(AspectoEncuesta.trato), 5);
      expect(cubit.state.recomendacion, 0);
      expect(cubit.state.pendientes, AspectoEncuesta.values.length - 1);
    });

    test('guardar incompleta no llama al repositorio', () async {
      cubit.puntuar(AspectoEncuesta.global, 5);
      final GuardadoEncuesta r = await cubit.guardar();
      expect(r.error, contains('Faltan'));
      verifyNever(() => repo.registrar(any()));
    });

    test('guardar completa envía todas las puntuaciones y quién responde', () async {
      when(() => repo.registrar(any())).thenAnswer((_) async => _encuesta());
      contestarTodo();
      cubit
        ..puntuar(AspectoEncuesta.limpieza, 2)
        ..fijarRespondidaPor(RespondidaPor.acompanante);
      final GuardadoEncuesta r = await cubit.guardar(comentario: '  Muy bien  ');
      expect(r.error, isNull);
      expect(r.encuesta?.id, 'e1');
      final NuevaEncuestaSatisfaccion enviada =
          verify(() => repo.registrar(captureAny())).captured.single as NuevaEncuestaSatisfaccion;
      expect(enviada.rechazada, isFalse);
      expect(enviada.respondidaPor, RespondidaPor.acompanante);
      expect(enviada.limpieza, 2);
      expect(enviada.valoracionGlobal, 4);
      expect(enviada.recomendacion, 9);
      expect(enviada.toRpcParams()['p_comentario'], 'Muy bien');
      expect(enviada.toRpcParams()['p_respondida_por'], 'acompanante');
      expect(cubit.state.guardando, isFalse);
    });

    test('rechazar envía una encuesta sin puntuaciones', () async {
      when(() => repo.registrar(any())).thenAnswer((_) async => _encuesta(rechazada: true));
      final GuardadoEncuesta r = await cubit.rechazar();
      expect(r.encuesta?.rechazada, isTrue);
      final NuevaEncuestaSatisfaccion enviada =
          verify(() => repo.registrar(captureAny())).captured.single as NuevaEncuestaSatisfaccion;
      expect(enviada.rechazada, isTrue);
      expect(enviada.toRpcParams()['p_valoracion_global'], isNull);
    });

    test('devuelve el error del servidor y deja de guardar', () async {
      when(() => repo.registrar(any())).thenThrow(
        const EncuestaSatisfaccionException('Este traslado ya tiene una encuesta registrada'),
      );
      contestarTodo();
      final GuardadoEncuesta r = await cubit.guardar();
      expect(r.error, 'Este traslado ya tiene una encuesta registrada');
      expect(cubit.state.guardando, isFalse);
    });
  });

  group('EncuestaTrasladoCubit', () {
    test('carga la encuesta existente', () async {
      when(() => repo.getByTraslado('t1')).thenAnswer((_) async => _encuesta());
      final EncuestaTrasladoCubit cubit = EncuestaTrasladoCubit(repo, trasladoId: 't1');
      await cubit.cargar();
      expect(cubit.state.cargando, isFalse);
      expect(cubit.state.registrada, isTrue);
      await cubit.close();
    });

    test('sin encuesta o con error no queda cargando', () async {
      when(() => repo.getByTraslado('t1')).thenAnswer((_) async => null);
      final EncuestaTrasladoCubit cubit = EncuestaTrasladoCubit(repo, trasladoId: 't1');
      await cubit.cargar();
      expect(cubit.state.registrada, isFalse);
      when(() => repo.getByTraslado('t1')).thenThrow(Exception('sin red'));
      await cubit.cargar();
      expect(cubit.state.error, isTrue);
      expect(cubit.state.cargando, isFalse);
      await cubit.close();
    });
  });
}
