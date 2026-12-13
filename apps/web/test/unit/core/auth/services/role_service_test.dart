import 'package:ambutrack_web/core/auth/enums/app_module.dart';
import 'package:ambutrack_web/core/auth/enums/user_role.dart';
import 'package:ambutrack_web/core/auth/services/role_service.dart';
import 'package:ambutrack_web/features/auth/domain/entities/user_entity.dart';
import 'package:ambutrack_web/features/auth/domain/repositories/auth_repository.dart';
import 'package:ambutrack_web/features/personal/domain/repositories/personal_repository.dart';
import 'package:flutter_test/flutter_test.dart';

/// AuthRepository mínimo: solo expone el usuario actual
class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository(this.currentUser);

  @override
  final UserEntity? currentUser;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// PersonalRepository sin uso en estas pruebas
class _FakePersonalRepository implements PersonalRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

RoleService _servicio(String? rol, {List<String> roles = const <String>[]}) {
  final UserEntity user = UserEntity(
    uid: 'u1',
    email: 'u1@test.local',
    emailVerified: true,
    createdAt: DateTime(2026),
    rol: rol,
    roles: roles,
  );
  return RoleService(_FakeAuthRepository(user), _FakePersonalRepository());
}

void main() {
  group('RoleService.esSoloOperativoSync', () {
    test('conductor o sanitario sin otros roles → solo operativo', () {
      expect(_servicio('conductor').esSoloOperativoSync(), isTrue);
      expect(_servicio('sanitario', roles: <String>['conductor']).esSoloOperativoSync(), isTrue);
    });

    test('con algún rol de gestión adicional → NO es solo operativo', () {
      expect(_servicio('conductor', roles: <String>['coordinador']).esSoloOperativoSync(), isFalse);
      expect(_servicio('jefe_trafico').esSoloOperativoSync(), isFalse);
    });

    test('usuario sin rol (operador por defecto) → NO es solo operativo', () {
      expect(_servicio(null).esSoloOperativoSync(), isFalse);
    });
  });

  group('RoleService.getRolDashboardSync', () {
    test('usa el rol principal si no es operativo', () {
      expect(_servicio('jefe_personal', roles: <String>['conductor']).getRolDashboardSync(), UserRole.jefePersonal);
    });

    test('si el principal es operativo usa el primer rol de gestión', () {
      expect(_servicio('conductor', roles: <String>['coordinador']).getRolDashboardSync(), UserRole.coordinador);
    });
  });

  group('RoleService CRUD síncrono (multirol = unión)', () {
    test('coordinador solo consulta vehículos; con jefe de tráfico puede crear', () {
      expect(_servicio('coordinador').canCreateSync(AppModule.vehiculos), isFalse);
      expect(_servicio('coordinador').canUpdateSync(AppModule.vehiculos), isFalse);
      expect(_servicio('coordinador', roles: <String>['jefe_trafico']).canCreateSync(AppModule.vehiculos), isTrue);
    });

    test('admin puede todo en cualquier módulo', () {
      final RoleService admin = _servicio('admin');
      expect(admin.canCreateSync(AppModule.personal), isTrue);
      expect(admin.canUpdateSync(AppModule.servicios), isTrue);
      expect(admin.canDeleteSync(AppModule.vehiculos), isTrue);
    });
  });
}
