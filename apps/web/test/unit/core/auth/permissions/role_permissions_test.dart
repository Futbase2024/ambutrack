import 'package:ambutrack_web/core/auth/enums/user_role.dart';
import 'package:ambutrack_web/core/auth/permissions/role_permissions.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('RolePermissions.hasAccessToRoute', () {
    group('Dashboard (/) - Caso especial', () {
      test('Admin tiene acceso a /', () {
        expect(RolePermissions.hasAccessToRoute(UserRole.admin, '/'), isTrue);
      });

      test('Jefe Personal tiene acceso a /', () {
        expect(RolePermissions.hasAccessToRoute(UserRole.jefePersonal, '/'), isTrue);
      });

      test('Dashboard NO permite acceso a rutas administrativas', () {
        // Conductor tiene Dashboard pero ningún módulo de administración
        expect(
          RolePermissions.hasAccessToRoute(UserRole.conductor, '/administracion/usuarios-roles'),
          isFalse,
          reason: 'Dashboard (/) solo debe coincidir exactamente con /',
        );
      });

      test('Dashboard NO permite acceso a /administracion/*', () {
        final List<String> prohibitedRoutes = <String>[
          '/administracion/usuarios-roles',
          '/administracion/configuracion-general',
          '/administracion/auditorias-logs',
          '/administracion/permisos-acceso',
          '/administracion/contratos',
        ];

        for (final String route in prohibitedRoutes) {
          expect(
            RolePermissions.hasAccessToRoute(UserRole.conductor, route),
            isFalse,
            reason: 'Dashboard no debe permitir acceso a $route',
          );
        }
      });
    });

    group('Rutas de Personal', () {
      test('Jefe Personal tiene acceso a /personal', () {
        expect(RolePermissions.hasAccessToRoute(UserRole.jefePersonal, '/personal'), isTrue);
      });

      test('Jefe Personal tiene acceso a submódulos de personal', () {
        final List<String> allowedRoutes = <String>[
          '/personal/formacion',
          '/personal/documentacion',
          '/personal/ausencias',
          '/personal/vacaciones',
          '/personal/evaluaciones',
          '/personal/historial-medico',
          '/personal/equipamiento',
        ];

        for (final String route in allowedRoutes) {
          expect(
            RolePermissions.hasAccessToRoute(UserRole.jefePersonal, route),
            isTrue,
            reason: 'Jefe Personal debe tener acceso a $route',
          );
        }
      });

      test('NO permite acceso a rutas con prefijo similar', () {
        expect(
          RolePermissions.hasAccessToRoute(UserRole.jefePersonal, '/personalx'),
          isFalse,
          reason: '/personalx no es un segmento completo de /personal',
        );
      });

      test('Conductor NO tiene acceso a /personal', () {
        expect(RolePermissions.hasAccessToRoute(UserRole.conductor, '/personal'), isFalse);
      });
    });

    group('Rutas de Administración', () {
      test('Admin tiene acceso a todas las rutas de administración', () {
        final List<String> adminRoutes = <String>[
          '/administracion/usuarios-roles',
          '/administracion/configuracion-general',
          '/administracion/auditorias-logs',
          '/administracion/permisos-acceso',
          '/administracion/contratos',
        ];

        for (final String route in adminRoutes) {
          expect(
            RolePermissions.hasAccessToRoute(UserRole.admin, route),
            isTrue,
            reason: 'Admin debe tener acceso a $route',
          );
        }
      });

      test('Jefe Personal tiene acceso a administración de usuarios', () {
        final List<String> allowedRoutes = <String>[
          '/administracion/usuarios-roles',
          '/administracion/configuracion-general',
          '/administracion/auditorias-logs',
          '/administracion/permisos-acceso',
        ];

        for (final String route in allowedRoutes) {
          expect(
            RolePermissions.hasAccessToRoute(UserRole.jefePersonal, route),
            isTrue,
            reason: 'Jefe Personal debe tener acceso a $route',
          );
        }
      });

      test('Jefe Personal NO tiene acceso a contratos', () {
        expect(RolePermissions.hasAccessToRoute(UserRole.jefePersonal, '/administracion/contratos'), isFalse);
      });

      test('Jefe de Tráfico tiene acceso a usuarios-roles', () {
        expect(RolePermissions.hasAccessToRoute(UserRole.jefeTrafic, '/administracion/usuarios-roles'), isTrue);
      });
    });

    group('Segmentos de ruta completos', () {
      test('Coincidencia exacta funciona', () {
        expect(RolePermissions.hasAccessToRoute(UserRole.jefePersonal, '/personal'), isTrue);
      });

      test('Submódulo con / funciona', () {
        expect(RolePermissions.hasAccessToRoute(UserRole.jefePersonal, '/personal/formacion'), isTrue);
      });

      test('Prefijo sin / se rechaza', () {
        expect(
          RolePermissions.hasAccessToRoute(UserRole.jefePersonal, '/personalxxx'),
          isFalse,
          reason: 'No es un segmento completo',
        );
      });
    });

    group('Normalización de rutas', () {
      test('Ruta con trailing slash se normaliza', () {
        expect(
          RolePermissions.hasAccessToRoute(UserRole.jefePersonal, '/personal/'),
          isTrue,
          reason: 'Debe normalizar /personal/ a /personal',
        );
      });

      test('Root (/) no se normaliza', () {
        expect(RolePermissions.hasAccessToRoute(UserRole.jefePersonal, '/'), isTrue);
      });
    });

    group('Admin - Acceso total', () {
      test('Admin tiene acceso a cualquier ruta', () {
        final List<String> anyRoutes = <String>[
          '/',
          '/dashboard',
          '/personal',
          '/vehiculos',
          '/servicios',
          '/administracion/usuarios-roles',
          '/administracion/configuracion-general',
          '/operaciones',
          '/informes',
          '/cualquier/ruta/arbitraria',
        ];

        for (final String route in anyRoutes) {
          expect(
            RolePermissions.hasAccessToRoute(UserRole.admin, route),
            isTrue,
            reason: 'Admin debe tener acceso a $route',
          );
        }
      });
    });

    group('Roles operativos (conductor/sanitario)', () {
      test('No tienen ningún módulo web (trabajan en la app móvil)', () {
        for (final UserRole role in <UserRole>[UserRole.conductor, UserRole.sanitario]) {
          expect(RolePermissions.getModulesForRole(role), isEmpty, reason: '$role no usa la web');
        }
      });

      test('Conductor NO tiene acceso a ninguna ruta de gestión', () {
        final List<String> prohibitedRoutes = <String>[
          '/',
          '/personal',
          '/personal/ausencias',
          '/cuadrante/asignaciones',
          '/vehiculos',
          '/servicios/servicios',
          '/administracion/usuarios-roles',
        ];

        for (final String route in prohibitedRoutes) {
          expect(
            RolePermissions.hasAccessToRoute(UserRole.conductor, route),
            isFalse,
            reason: 'Conductor NO debe tener acceso a $route',
          );
        }
      });
    });

    group('Módulos sin ruta eliminados', () {
      test('Nadie salvo admin accede a rutas inexistentes (/operaciones, /calendario, /mis-*)', () {
        const List<String> rutas = <String>[
          '/operaciones',
          '/operaciones/comunicaciones',
          '/calendario',
          '/mis-turnos',
          '/mis-servicios',
          '/mis-ausencias',
        ];
        for (final UserRole role in UserRole.values.where((UserRole r) => r != UserRole.admin)) {
          for (final String ruta in rutas) {
            expect(RolePermissions.hasAccessToRoute(role, ruta), isFalse, reason: '$role → $ruta');
          }
        }
      });
    });

    group('Servicios (prefijo /servicios)', () {
      test('El módulo servicios da acceso a las subrutas reales', () {
        for (final String ruta in <String>[
          '/servicios/servicios',
          '/servicios/estado',
          '/servicios/generar-diarios',
          '/servicios/rutas',
        ]) {
          expect(RolePermissions.hasAccessToRoute(UserRole.operador, ruta), isTrue, reason: ruta);
          expect(RolePermissions.hasAccessToRoute(UserRole.coordinador, ruta), isTrue, reason: ruta);
        }
      });

      test('Sin el módulo servicios no hay acceso a sus subrutas', () {
        expect(RolePermissions.hasAccessToRoute(UserRole.mecanico, '/servicios/estado'), isFalse);
        expect(RolePermissions.hasAccessToRoute(UserRole.operador, '/serviciosx'), isFalse);
      });
    });

    group('Coordinador', () {
      test('Consulta la flota: vehículos, ficha y geolocalización', () {
        for (final String ruta in <String>['/vehiculos', '/flota/vehiculo/abc', '/flota/geolocalizacion']) {
          expect(RolePermissions.hasAccessToRoute(UserRole.coordinador, ruta), isTrue, reason: ruta);
        }
      });

      test('No accede a la gestión técnica de la flota', () {
        for (final String ruta in <String>['/flota/mantenimiento-preventivo', '/taller/ordenes-reparacion']) {
          expect(RolePermissions.hasAccessToRoute(UserRole.coordinador, ruta), isFalse, reason: ruta);
        }
      });
    });

    group('Mecánico', () {
      test('Mantiene taller y repuestos de taller', () {
        for (final String ruta in <String>['/taller/repuestos', '/taller/ordenes-reparacion', '/flota/itv-revisiones']) {
          expect(RolePermissions.hasAccessToRoute(UserRole.mecanico, ruta), isTrue, reason: ruta);
        }
      });

      test('Ya NO accede al almacén sanitario (es del responsable de farmacia)', () {
        for (final String ruta in <String>[
          '/almacen/dashboard',
          '/almacen/movimientos',
          '/almacen/solicitudes',
          '/almacen/oxigeno',
          '/almacen/proveedores',
          '/almacen/productos',
        ]) {
          expect(RolePermissions.hasAccessToRoute(UserRole.mecanico, ruta), isFalse, reason: ruta);
        }
      });
    });

    group('Regresión - Bug crítico de permisos', () {
      test('CRÍTICO: Dashboard (/) no debe permitir acceso a /administracion/*', () {
        // Este es el bug que se descubrió: Dashboard (/) permitía acceso a TODO
        // porque todas las rutas empiezan con /

        // Se usa un rol con Dashboard pero sin módulos de administración
        for (final UserRole role in <UserRole>[UserRole.conductor, UserRole.sanitario]) {
          expect(
            RolePermissions.hasAccessToRoute(role, '/administracion/usuarios-roles'),
            isFalse,
            reason: 'Este era el bug crítico: Dashboard permitía bypass de permisos',
          );
        }
      });

      test('Jefes y coordinador SÍ pueden gestionar usuarios', () {
        final List<UserRole> rolesWithUserManagement = <UserRole>[
          UserRole.admin,
          UserRole.jefePersonal,
          UserRole.jefeTrafic,
          UserRole.coordinador,
        ];

        for (final UserRole role in rolesWithUserManagement) {
          expect(
            RolePermissions.hasAccessToRoute(role, '/administracion/usuarios-roles'),
            isTrue,
            reason: '$role debe poder gestionar usuarios',
          );
        }
      });

      test('CRÍTICO: Usuarios sin privilegios no pueden acceder a gestión de usuarios', () {
        final List<UserRole> rolesWithoutUserManagement = <UserRole>[
          UserRole.administrativo,
          UserRole.conductor,
          UserRole.sanitario,
          UserRole.jefeMantenimiento,
          UserRole.responsableFarmacia,
          UserRole.mecanico,
          UserRole.operador,
        ];

        for (final UserRole role in rolesWithoutUserManagement) {
          expect(
            RolePermissions.hasAccessToRoute(role, '/administracion/usuarios-roles'),
            isFalse,
            reason: '$role NO debe poder gestionar usuarios',
          );
        }
      });
    });
  });
}
