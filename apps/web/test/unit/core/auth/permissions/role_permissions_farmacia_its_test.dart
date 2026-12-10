import 'package:ambutrack_web/core/auth/enums/app_module.dart';
import 'package:ambutrack_web/core/auth/enums/user_role.dart';
import 'package:ambutrack_web/core/auth/permissions/role_permissions.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Rol responsable_farmacia y módulo ITS', () {
    const List<String> rutasAlmacen = <String>[
      '/almacen/dashboard',
      '/almacen/movimientos',
      '/almacen/solicitudes',
      '/almacen/proveedores',
      '/almacen/productos',
      '/flota/stock-equipamiento',
      '/tablas/plantillas-equipamiento',
      '/flota/vehiculo/abc/stock',
    ];

    test('Responsable de farmacia accede al almacén sanitario, la dotación y la ITS', () {
      for (final String ruta in <String>[...rutasAlmacen, '/flota/its', '/vehiculos', '/']) {
        expect(
          RolePermissions.hasAccessToRoute(UserRole.responsableFarmacia, ruta),
          isTrue,
          reason: 'responsable_farmacia debe acceder a $ruta',
        );
      }
    });

    test('Responsable de farmacia NO accede a la mecánica ni a administración', () {
      for (final String ruta in <String>[
        '/flota/itv-revisiones',
        '/taller/ordenes-reparacion',
        '/flota/mantenimiento-preventivo',
        '/personal',
        '/administracion/usuarios-roles',
      ]) {
        expect(
          RolePermissions.hasAccessToRoute(UserRole.responsableFarmacia, ruta),
          isFalse,
          reason: 'responsable_farmacia NO debe acceder a $ruta',
        );
      }
    });

    test('Jefe de mantenimiento ya NO accede al almacén sanitario ni a la dotación', () {
      for (final String ruta in rutasAlmacen) {
        expect(
          RolePermissions.hasAccessToRoute(UserRole.jefeMantenimiento, ruta),
          isFalse,
          reason: 'jefe_mantenimiento NO debe acceder a $ruta',
        );
      }
    });

    test('Jefe de mantenimiento conserva la mecánica y gana la ITS', () {
      for (final String ruta in <String>[
        '/flota/its',
        '/flota/itv-revisiones',
        '/taller/ordenes-reparacion',
        '/taller/proveedores',
        '/vehiculos',
      ]) {
        expect(RolePermissions.hasAccessToRoute(UserRole.jefeMantenimiento, ruta), isTrue, reason: ruta);
      }
    });

    test('Admin ve el módulo ITS', () {
      expect(RolePermissions.hasAccessToModule(UserRole.admin, AppModule.its), isTrue);
      expect(RolePermissions.hasAccessToRoute(UserRole.admin, '/flota/its'), isTrue);
    });

    test('responsable_farmacia es rol de gestión y se lee desde la BD', () {
      expect(UserRole.fromString('responsable_farmacia'), UserRole.responsableFarmacia);
      expect(UserRole.responsableFarmacia.isManager, isTrue);
    });
  });
}
