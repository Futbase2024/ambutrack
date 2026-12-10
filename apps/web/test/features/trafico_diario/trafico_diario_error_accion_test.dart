import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/servicios/servicios/domain/repositories/traslado_repository.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/bloc/trafico_diario_bloc.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/bloc/trafico_diario_event.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/bloc/trafico_diario_state.dart';
import 'package:flutter_test/flutter_test.dart';

const String _errorIts =
    'El vehículo 1234ABC tiene la ITS caducada o desfavorable y no se puede asignar. '
    'Solo administración puede forzarlo.';

/// Repositorio falso: carga dos traslados y rechaza asignar el que esté en [rechazados]
class _RepoFalso extends Fake implements TrasladoRepository {
  final Set<String> rechazados = <String>{};

  @override
  Future<List<TrasladoEntity>> getByServiciosYFecha({
    required List<String> idsServiciosRecurrentes,
    required DateTime fecha,
  }) async => const <TrasladoEntity>[TrasladoEntity(id: 'a'), TrasladoEntity(id: 'b')];

  @override
  Stream<List<TrasladoEntity>> watchByIds(List<String> ids) => const Stream<List<TrasladoEntity>>.empty();

  @override
  Future<TrasladoEntity> asignarRecursos({
    required String id,
    String? idConductor,
    String? idVehiculo,
    String? matriculaVehiculo,
    String? idTecnico,
  }) async {
    if (rechazados.contains(id)) {
      throw Exception(_errorIts);
    }
    return TrasladoEntity(id: id, idPersonalConductor: idConductor, idVehiculo: idVehiculo);
  }
}

List<TrasladoEntity> _traslados(TraficoDiarioState s) => s.maybeWhen(
  loaded: (List<TrasladoEntity> t, String q, String? e, String? c, bool r, bool g, DateTime? h, String? ea) => t,
  orElse: () => const <TrasladoEntity>[],
);

String? _errorAccion(TraficoDiarioState s) => s.maybeWhen(
  loaded: (List<TrasladoEntity> t, String q, String? e, String? c, bool r, bool g, DateTime? h, String? ea) => ea,
  orElse: () => null,
);

Future<TraficoDiarioBloc> _blocCargado(_RepoFalso repo) async {
  final TraficoDiarioBloc bloc = TraficoDiarioBloc(repo)
    ..add(
      TraficoDiarioEvent.loadTrasladosRequested(
        idsServiciosRecurrentes: const <String>['s1'],
        fecha: DateTime(2026, 12, 3),
      ),
    );
  await bloc.stream.firstWhere((TraficoDiarioState s) => _traslados(s).length == 2);
  return bloc;
}

const TraficoDiarioEvent _asignarAyB = TraficoDiarioEvent.asignarConductorMasivoRequested(
  idTraslados: <String>['a', 'b'],
  idConductor: 'c1',
  idVehiculo: 'v1',
  matriculaVehiculo: '1234ABC',
);

void main() {
  test('si la BD rechaza una asignación, avisa del error sin perder los traslados', () async {
    final _RepoFalso repo = _RepoFalso()..rechazados.add('b');
    final TraficoDiarioBloc bloc = await _blocCargado(repo);

    bloc.add(_asignarAyB);
    final TraficoDiarioState s = await bloc.stream.firstWhere((TraficoDiarioState s) => _errorAccion(s) != null);

    expect(_errorAccion(s), contains('1 de 2 traslados'));
    expect(_errorAccion(s), contains('ITS caducada o desfavorable'));
    expect(_traslados(s), hasLength(2), reason: 'la rejilla conserva los traslados');
    expect(_traslados(s).firstWhere((TrasladoEntity t) => t.id == 'a').idPersonalConductor, 'c1');
    await bloc.close();
  });

  test('un error repetido se vuelve a notificar', () async {
    final _RepoFalso repo = _RepoFalso()..rechazados.addAll(<String>['a', 'b']);
    final TraficoDiarioBloc bloc = await _blocCargado(repo);
    final List<String?> errores = <String?>[];
    final Future<void> escucha = bloc.stream.map(_errorAccion).take(3).forEach(errores.add);

    bloc
      ..add(_asignarAyB)
      ..add(_asignarAyB);
    await escucha.timeout(const Duration(seconds: 2));

    // error, limpieza, error: el listener de la página ve dos cambios a error
    expect(errores[0], isNotNull);
    expect(errores[1], isNull);
    expect(errores[2], errores[0]);
    await bloc.close();
  });
}
