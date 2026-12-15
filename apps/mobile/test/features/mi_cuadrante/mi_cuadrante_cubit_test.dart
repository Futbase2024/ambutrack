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
  int pedidos = 0;

  @override
  Future<List<TurnoEntity>> getMisTurnos(String idPersonal, {required DateTime desde}) async {
    desdePedido = desde;
    pedidos++;
    if (falla) {
      throw Exception('sin red');
    }
    return turnos;
  }

  @override
  Future<List<RegistroHorarioEntity>> getMisFichajes(
    String idPersonal, {
    required DateTime desde,
    required DateTime hasta,
  }) async =>
      const <RegistroHorarioEntity>[];

  @override
  Future<List<InicioTurnoEntity>> getMisIniciosTurno(
    String idPersonal, {
    required DateTime desde,
    required DateTime hasta,
  }) async =>
      const <InicioTurnoEntity>[];

  @override
  Future<EmpresaTenantEntity?> getEmpresa(String empresaId) async => null;

  @override
  Future<List<AusenciaEntity>> getMisAusencias(String idPersonal) async => const <AusenciaEntity>[];

  @override
  Future<List<VacacionesEntity>> getMisVacaciones(String idPersonal) async => const <VacacionesEntity>[];

  @override
  Future<List<TipoAusenciaEntity>> getTiposAusencia() async => const <TipoAusenciaEntity>[];

  @override
  Future<List<ExcepcionFestivoEntity>> getFestivos() async => const <ExcepcionFestivoEntity>[];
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

  test('semana actual: pide desde el lunes, filtra la semana y ordena', () async {
    final _RepoFalso repo = _RepoFalso(<TurnoEntity>[
      _turno('lejano', DateTime(2027, 2)),
      _turno('manana', DateTime(2026, 12, 12)),
      _turno('hoy-tarde', DateTime(2026, 12, 11), hora: '15:00'),
      _turno('hoy', DateTime(2026, 12, 11)),
    ]);
    final MiCuadranteCubit cubit = MiCuadranteCubit(repo, idPersonal: 'p1', ahora: () => hoy);

    await cubit.cargar();

    expect(repo.desdePedido, DateTime(2026, 12, 7));
    expect(cubit.state.status, MiCuadranteStatus.listo);
    expect(cubit.state.vista, VistaCuadrante.semana);
    expect(cubit.state.turnos.map((TurnoEntity t) => t.id), <String>['hoy', 'hoy-tarde', 'manana']);
    expect(cubit.state.porDia.keys, <DateTime>[DateTime(2026, 12, 11), DateTime(2026, 12, 12)]);
    expect(cubit.state.proximo?.id, 'hoy');
    await cubit.close();
  });

  test('ir hacia delante reutiliza lo cargado; ir hacia atrás vuelve a pedir', () async {
    final _RepoFalso repo = _RepoFalso(<TurnoEntity>[_turno('febrero', DateTime(2027, 2, 3))]);
    final MiCuadranteCubit cubit = MiCuadranteCubit(repo, idPersonal: 'p1', ahora: () => hoy);
    await cubit.cargar();
    repo.pedidos = 0;

    await cubit.cambiarVista(VistaCuadrante.mes);
    expect(repo.pedidos, 1, reason: 'el 1 de diciembre es anterior al lunes 7 ya cargado');
    expect(repo.desdePedido, DateTime(2026, 12));

    await cubit.siguiente();
    await cubit.siguiente();
    expect(repo.pedidos, 1);
    expect(cubit.state.ancla, DateTime(2027, 2));
    expect(cubit.state.turnos.map((TurnoEntity t) => t.id), <String>['febrero']);

    await cubit.cambiarVista(VistaCuadrante.anio);
    expect(repo.pedidos, 1, reason: '2027 empieza después del 1 de diciembre ya cargado');

    await cubit.anterior();
    expect(repo.desdePedido, DateTime(2026));
    expect(repo.pedidos, 2);
    await cubit.close();
  });

  test('verMes abre la vista mensual del mes elegido', () async {
    final MiCuadranteCubit cubit = MiCuadranteCubit(_RepoFalso(<TurnoEntity>[]), idPersonal: 'p1', ahora: () => hoy);
    await cubit.cargar();

    await cubit.verMes(DateTime(2027, 3, 15));

    expect(cubit.state.vista, VistaCuadrante.mes);
    expect(cubit.state.ancla, DateTime(2027, 3));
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
