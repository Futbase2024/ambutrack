import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:ambutrack_mobile/features/auth/presentation/bloc/auth_state.dart';
import 'package:ambutrack_mobile/features/notificaciones/domain/repositories/notificaciones_repository.dart';
import 'package:ambutrack_mobile/features/tramites/domain/repositories/vacaciones_repository.dart';
import 'package:ambutrack_mobile/features/tramites/presentation/bloc/vacaciones_bloc.dart';
import 'package:ambutrack_mobile/features/tramites/presentation/bloc/vacaciones_event.dart';
import 'package:ambutrack_mobile/features/tramites/presentation/bloc/vacaciones_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepo extends Mock implements VacacionesRepository {}

class _MockNotificaciones extends Mock implements NotificacionesRepository {}

class _MockAuth extends Mock implements AuthBloc {}

VacacionesEntity _vacacion(String estado) => VacacionesEntity(
  id: 'vac1',
  idPersonal: 'p1',
  fechaInicio: DateTime(2027, 1, 4),
  fechaFin: DateTime(2027, 1, 8),
  diasSolicitados: 5,
  estado: estado,
  activo: true,
);

void main() {
  late _MockRepo repo;
  late _MockNotificaciones notificaciones;
  late _MockAuth auth;
  late VacacionesBloc bloc;

  setUpAll(() => registerFallbackValue(_vacacion('pendiente')));

  setUp(() {
    repo = _MockRepo();
    notificaciones = _MockNotificaciones();
    auth = _MockAuth();
    final DateTime t = DateTime(2026);
    when(() => auth.state).thenReturn(
      AuthAuthenticated(
        user: UserEntity(id: 'u1', createdAt: t, updatedAt: t, email: 'tes@ejemplo.es'),
        personal: const TPersonalEntity(id: 'p1', nombre: 'ANA', apellidos: 'LÓPEZ'),
      ),
    );
    when(() => repo.getByPersonalId('p1')).thenAnswer((_) async => <VacacionesEntity>[]);
    when(
      () => notificaciones.notificarJefesPersonal(
        tipo: any(named: 'tipo'),
        titulo: any(named: 'titulo'),
        mensaje: any(named: 'mensaje'),
        entidadTipo: any(named: 'entidadTipo'),
        entidadId: any(named: 'entidadId'),
        metadata: any(named: 'metadata'),
      ),
    ).thenAnswer((_) async {});
    bloc = VacacionesBloc(repo, notificaciones, auth);
  });

  tearDown(() => bloc.close());

  Future<VacacionesState> crear(String estado) {
    when(() => repo.create(any())).thenAnswer((_) async => _vacacion(estado));
    bloc.add(VacacionesCreateRequested(_vacacion(estado)));
    return bloc.stream.firstWhere((VacacionesState s) => s is VacacionCreated || s is VacacionesError);
  }

  test('una solicitud pendiente avisa a los jefes de personal con el id del trámite', () async {
    expect(await crear('pendiente'), isA<VacacionCreated>());

    final VerificationResult v = verify(
      () => notificaciones.notificarJefesPersonal(
        tipo: 'vacacion_solicitada',
        titulo: any(named: 'titulo'),
        mensaje: captureAny(named: 'mensaje'),
        entidadTipo: 'vacacion',
        entidadId: 'vac1',
        metadata: any(named: 'metadata'),
      ),
    );
    expect(v.captured.single as String, contains('ANA LÓPEZ ha solicitado 5 días'));
  });

  test('si ya no está pendiente no avisa', () async {
    expect(await crear('aprobada'), isA<VacacionCreated>());
    verifyNever(
      () => notificaciones.notificarJefesPersonal(
        tipo: any(named: 'tipo'),
        titulo: any(named: 'titulo'),
        mensaje: any(named: 'mensaje'),
        entidadTipo: any(named: 'entidadTipo'),
        entidadId: any(named: 'entidadId'),
        metadata: any(named: 'metadata'),
      ),
    );
  });

  test('si falla el aviso, la solicitud se crea igualmente', () async {
    when(
      () => notificaciones.notificarJefesPersonal(
        tipo: any(named: 'tipo'),
        titulo: any(named: 'titulo'),
        mensaje: any(named: 'mensaje'),
        entidadTipo: any(named: 'entidadTipo'),
        entidadId: any(named: 'entidadId'),
        metadata: any(named: 'metadata'),
      ),
    ).thenThrow(Exception('push caído'));

    expect(await crear('pendiente'), isA<VacacionCreated>());
  });

  test('si falla el alta, error', () async {
    when(() => repo.create(any())).thenThrow(Exception('RLS'));
    bloc.add(VacacionesCreateRequested(_vacacion('pendiente')));

    expect(await bloc.stream.firstWhere((VacacionesState s) => s is VacacionesError), isA<VacacionesError>());
  });
}
