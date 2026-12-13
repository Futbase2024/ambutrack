import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_mobile/features/mi_cuadrante/domain/repositories/mi_cuadrante_repository.dart';
import 'package:ambutrack_mobile/features/mi_cuadrante/presentation/cubit/mi_cuadrante_cubit.dart';
import 'package:ambutrack_mobile/features/mi_cuadrante/presentation/cubit/mi_cuadrante_state.dart';
import 'package:flutter_test/flutter_test.dart';

class _RepoFalso implements MiCuadranteRepository {
  _RepoFalso(this.turnos, {this.falla = false});

  final List<TurnoEntity> turnos;
  final bool falla;
  DateTime? desdePedido;

  @override
  Future<List<TurnoEntity>> getMisTurnos(String idPersonal, {required DateTime desde}) async {
    desdePedido = desde;
    if (falla) {
      throw Exception('sin red');
    }
    return turnos;
  }
}

TurnoEntity _turno(String id, DateTime dia, {String hora = '07:00'}) => TurnoEntity(
      id: id,
      idPersonal: 'p1',
      nombrePersonal: 'PRUEBA',
      tipoTurno: TipoTurno.manana,
      fechaInicio: dia,
      fechaFin: dia,
      horaInicio: hora,
      horaFin: '15:00',
    );

void main() {
  final DateTime hoy = DateTime(2026, 12, 11, 10);

  test('pide desde hace 7 días, descarta lo posterior a 5 semanas y ordena', () async {
    final _RepoFalso repo = _RepoFalso(<TurnoEntity>[
      _turno('lejano', DateTime(2027, 2)),
      _turno('manana', DateTime(2026, 12, 12)),
      _turno('hoy-tarde', DateTime(2026, 12, 11), hora: '15:00'),
      _turno('hoy', DateTime(2026, 12, 11)),
    ]);
    final MiCuadranteCubit cubit = MiCuadranteCubit(repo, idPersonal: 'p1', ahora: () => hoy);

    await cubit.cargar();

    expect(repo.desdePedido, DateTime(2026, 12, 4));
    expect(cubit.state.status, MiCuadranteStatus.listo);
    expect(cubit.state.turnos.map((TurnoEntity t) => t.id), <String>['hoy', 'hoy-tarde', 'manana']);
    expect(cubit.state.porDia.keys, <DateTime>[DateTime(2026, 12, 11), DateTime(2026, 12, 12)]);
    await cubit.close();
  });

  test('un fallo deja el estado en error con mensaje', () async {
    final MiCuadranteCubit cubit = MiCuadranteCubit(_RepoFalso(<TurnoEntity>[], falla: true), idPersonal: 'p1');

    await cubit.cargar();

    expect(cubit.state.status, MiCuadranteStatus.error);
    expect(cubit.state.error, isNotNull);
    await cubit.close();
  });
}
