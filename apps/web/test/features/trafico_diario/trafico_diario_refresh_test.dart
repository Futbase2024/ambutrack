import 'dart:async';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/servicios/servicios/domain/repositories/traslado_repository.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/bloc/trafico_diario_bloc.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/bloc/trafico_diario_event.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/bloc/trafico_diario_state.dart';
import 'package:flutter_test/flutter_test.dart';

/// Repositorio falso: devuelve la lista que haya en [respuesta] y registra las consultas
class _RepoFalso extends Fake implements TrasladoRepository {
  List<TrasladoEntity> respuesta = <TrasladoEntity>[];
  final List<(List<String>, DateTime)> consultas = <(List<String>, DateTime)>[];

  @override
  Future<List<TrasladoEntity>> getByServiciosYFecha({
    required List<String> idsServiciosRecurrentes,
    required DateTime fecha,
  }) async {
    consultas.add((idsServiciosRecurrentes, fecha));
    return respuesta;
  }

  @override
  Stream<List<TrasladoEntity>> watchByIds(List<String> ids) => const Stream<List<TrasladoEntity>>.empty();
}

List<TrasladoEntity> _traslados(TraficoDiarioState s) => s.maybeWhen(
  loaded: (List<TrasladoEntity> t, String q, String? e, String? c, bool r, bool g, DateTime? h, String? ea) => t,
  orElse: () => const <TrasladoEntity>[],
);

String? _estadoFilter(TraficoDiarioState s) => s.maybeWhen(
  loaded: (List<TrasladoEntity> t, String q, String? e, String? c, bool r, bool g, DateTime? h, String? ea) => e,
  orElse: () => null,
);

Future<void> _esperar(TraficoDiarioBloc bloc, bool Function(TraficoDiarioState) cond) =>
    bloc.stream.firstWhere(cond).timeout(const Duration(seconds: 2));

void main() {
  final DateTime dia = DateTime(2026, 12, 3);

  test('refrescar vuelve a consultar los mismos servicios y fecha y trae los traslados nuevos', () async {
    final _RepoFalso repo = _RepoFalso()..respuesta = const <TrasladoEntity>[TrasladoEntity(id: 'a')];
    final TraficoDiarioBloc bloc = TraficoDiarioBloc(repo)
      ..add(TraficoDiarioEvent.loadTrasladosRequested(idsServiciosRecurrentes: const <String>['s1'], fecha: dia));
    await _esperar(bloc, (TraficoDiarioState s) => _traslados(s).length == 1);

    bloc.add(const TraficoDiarioEvent.filterByEstadoChanged(estado: 'pendiente'));
    await _esperar(bloc, (TraficoDiarioState s) => _estadoFilter(s) == 'pendiente');

    repo.respuesta = const <TrasladoEntity>[TrasladoEntity(id: 'a'), TrasladoEntity(id: 'b')];
    bloc.add(const TraficoDiarioEvent.refreshRequested());
    await _esperar(bloc, (TraficoDiarioState s) => _traslados(s).length == 2);

    expect(repo.consultas, hasLength(2));
    expect(repo.consultas.last.$1, <String>['s1']);
    expect(repo.consultas.last.$2, dia);
    expect(_estadoFilter(bloc.state), 'pendiente', reason: 'el refresco conserva los filtros');
    await bloc.close();
  });

  test('refrescar sin consulta previa no hace nada', () async {
    final _RepoFalso repo = _RepoFalso();
    final TraficoDiarioBloc bloc = TraficoDiarioBloc(repo)..add(const TraficoDiarioEvent.refreshRequested());
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(repo.consultas, isEmpty);
    expect(bloc.state, const TraficoDiarioState.initial());
    await bloc.close();
  });
}
