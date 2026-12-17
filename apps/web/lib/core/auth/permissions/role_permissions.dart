import 'package:ambutrack_web/core/auth/enums/app_module.dart';
import 'package:ambutrack_web/core/auth/enums/user_role.dart';

/// Mapa de permisos por rol
///
/// Define qué módulos puede acceder cada rol del sistema.
class RolePermissions {
  /// Obtiene los módulos permitidos para un rol
  static List<AppModule> getModulesForRole(UserRole role) {
    return _roleModuleMap[role] ?? <AppModule>[];
  }

  /// Verifica si un rol tiene acceso a un módulo específico
  static bool hasAccessToModule(UserRole role, AppModule module) {
    // Admin tiene acceso a todo
    if (role == UserRole.admin) {
      return true;
    }

    final List<AppModule> allowedModules = getModulesForRole(role);
    return allowedModules.contains(module);
  }

  /// Verifica si un rol tiene acceso a una ruta específica
  static bool hasAccessToRoute(UserRole role, String route) {
    // Admin tiene acceso a todo
    if (role == UserRole.admin) {
      return true;
    }

    final List<AppModule> allowedModules = getModulesForRole(role);

    // Normalizar la ruta (quitar trailing slash para comparación consistente)
    final String normalizedRoute = route.endsWith('/') && route != '/'
        ? route.substring(0, route.length - 1)
        : route;

    // Equipamiento de un vehículo concreto (/flota/vehiculo/:id/stock):
    // no cuelga de ninguna ruta de módulo, se controla con "Stock / Equipamiento"
    if (_equipamientoVehiculoRoute.hasMatch(normalizedRoute)) {
      return allowedModules.contains(AppModule.stockEquipamiento);
    }

    // Ficha completa de un vehículo (/flota/vehiculo/:id): mismo permiso que "Vehículos"
    if (_fichaVehiculoRoute.hasMatch(normalizedRoute)) {
      return allowedModules.contains(AppModule.vehiculos);
    }

    return allowedModules.any((AppModule module) {
      final String moduleRoute = module.route;

      // Caso especial: Dashboard (/) solo debe coincidir exactamente con /
      if (moduleRoute == '/') {
        return normalizedRoute == '/';
      }

      // Para otras rutas: la ruta debe empezar con la ruta del módulo
      // Y si no es exacta, debe tener un / después para evitar coincidencias parciales
      if (normalizedRoute == moduleRoute) {
        return true;
      }

      if (normalizedRoute.startsWith(moduleRoute)) {
        // Verificar que sea un segmento completo
        // Ej: /personal/formacion debe coincidir con /personal
        // pero /personalx no debe coincidir
        final String remaining = normalizedRoute.substring(moduleRoute.length);
        return remaining.isEmpty || remaining.startsWith('/');
      }

      return false;
    });
  }

  /// Ruta de equipamiento de un vehículo concreto
  static final RegExp _equipamientoVehiculoRoute = RegExp(r'^/flota/vehiculo/[^/]+/stock$');

  /// Ruta de la ficha completa de un vehículo
  static final RegExp _fichaVehiculoRoute = RegExp(r'^/flota/vehiculo/[^/]+$');

  /// Mapa de rol → módulos permitidos
  static final Map<UserRole, List<AppModule>> _roleModuleMap =
      <UserRole, List<AppModule>>{
    // ===== ADMIN =====
    // Acceso total al sistema
    UserRole.admin: AppModule.values,

    // ===== JEFE DE PERSONAL =====
    // Gestión RRHH, turnos, ausencias, vacaciones, tablas, administración
    UserRole.jefePersonal: <AppModule>[
      AppModule.dashboard,
      AppModule.miPerfil,
      // Personal completo
      AppModule.personal,
      AppModule.formacion,
      AppModule.documentacionPersonal,
      AppModule.ausencias,
      AppModule.vacaciones,
      AppModule.evaluaciones,
      AppModule.historialMedico,
      AppModule.equipamientoPersonal,
      // Turnos y cuadrantes
      AppModule.turnos,
      AppModule.cuadrantes,
      AppModule.plantillasTurnos,
      AppModule.dotaciones,
      AppModule.asignaciones,
      // Tablas maestras
      AppModule.centrosHospitalarios,
      AppModule.motivosTraslado,
      AppModule.tiposTraslado,
      AppModule.motivosCancelacion,
      AppModule.localidades,
      AppModule.provincias,
      AppModule.tiposVehiculo,
      AppModule.facultativos,
      AppModule.tiposPaciente,
      AppModule.protocolos,
      AppModule.categoriasVehiculos,
      AppModule.especialidades,
      // Reportes
      AppModule.reportesPersonal,
      AppModule.reportesControlHorario,
      // Administración
      AppModule.incidencias,
      AppModule.usuariosRoles,
      AppModule.permisosAcceso,
      AppModule.auditorias,
      AppModule.configuracionGeneral,
      // Configuración
      AppModule.configuracion,
    ],

    // ===== JEFE DE TRÁFICO =====
    // Operaciones, servicios, vehículos, tablas, administración
    UserRole.jefeTrafic: <AppModule>[
      AppModule.dashboard,
      AppModule.miPerfil,
      // Servicios
      AppModule.servicios,
      AppModule.pacientes,
      AppModule.urgentes,
      AppModule.planificar,
      AppModule.historico,
      AppModule.agendaPendientes,
      // Personal
      AppModule.personal,
      // Vehículos
      AppModule.vehiculos,
      AppModule.mantenimiento,
      AppModule.itv,
      AppModule.documentacionVehiculos,
      AppModule.geolocalizacion,
      AppModule.consumoKm,
      AppModule.historialAverias,
      AppModule.stockEquipamiento,
      // Cuadrantes
      AppModule.cuadrantes,
      AppModule.dotaciones,
      AppModule.asignaciones,
      // Bases
      AppModule.bases,
      // Taller
      AppModule.talleres,
      AppModule.ordenesReparacion,
      AppModule.historialReparaciones,
      AppModule.controlRepuestos,
      AppModule.repuestosTaller,
      AppModule.alertasMantenimiento,
      AppModule.proveedores,
      // Tablas maestras
      AppModule.centrosHospitalarios,
      AppModule.motivosTraslado,
      AppModule.tiposTraslado,
      AppModule.motivosCancelacion,
      AppModule.localidades,
      AppModule.provincias,
      AppModule.tiposVehiculo,
      AppModule.facultativos,
      AppModule.tiposPaciente,
      AppModule.protocolos,
      AppModule.categoriasVehiculos,
      AppModule.especialidades,
      // Reportes
      AppModule.reportesServicios,
      AppModule.estadisticasFlota,
      AppModule.reportesSatisfaccion,
      AppModule.reportesCostes,
      // Administración
      AppModule.contratos,
      AppModule.incidencias,
      AppModule.usuariosRoles,
      AppModule.permisosAcceso,
      AppModule.auditorias,
      AppModule.configuracionGeneral,
      // Configuración
      AppModule.configuracion,
    ],

    // ===== COORDINADOR =====
    // Supervisión operativa, incidencias, consulta de flota, tablas, administración (consulta)
    UserRole.coordinador: <AppModule>[
      AppModule.dashboard,
      AppModule.miPerfil,
      // Servicios
      AppModule.servicios,
      AppModule.pacientes,
      AppModule.urgentes,
      AppModule.planificar,
      AppModule.historico,
      AppModule.agendaPendientes,
      // Flota (consulta: planifica servicios). RLS: tvehiculos y thistorial_ubicaciones legibles
      AppModule.vehiculos,
      AppModule.geolocalizacion,
      // Cuadrantes
      AppModule.cuadrantes,
      AppModule.dotaciones,
      AppModule.asignaciones,
      // Tablas maestras
      AppModule.centrosHospitalarios,
      AppModule.motivosTraslado,
      AppModule.tiposTraslado,
      AppModule.motivosCancelacion,
      AppModule.localidades,
      AppModule.provincias,
      AppModule.tiposVehiculo,
      AppModule.facultativos,
      AppModule.tiposPaciente,
      AppModule.protocolos,
      AppModule.categoriasVehiculos,
      AppModule.especialidades,
      // Administración
      AppModule.incidencias,
      AppModule.usuariosRoles,
      AppModule.permisosAcceso,
      AppModule.auditorias,
      AppModule.configuracionGeneral,
      // Configuración
      AppModule.configuracion,
    ],

    // ===== ADMINISTRATIVO =====
    // Gestión documental y contratos
    UserRole.administrativo: <AppModule>[
      AppModule.dashboard,
      AppModule.miPerfil,
      // Contratos
      AppModule.contratos,
      // Documentación
      AppModule.documentacionPersonal,
      AppModule.documentacionVehiculos,
      // Personal (solo lectura)
      AppModule.personal,
      // Vehículos (solo lectura)
      AppModule.vehiculos,
      // Administración
      AppModule.incidencias,
    ],

    // ===== CONDUCTOR / SANITARIO =====
    // No usan la web: su trabajo está en la app móvil. Si solo tienen roles
    // operativos, AuthGuard les muestra /usa-app-movil y nada más.
    UserRole.conductor: <AppModule>[],
    UserRole.sanitario: <AppModule>[],

    // ===== GESTOR DE FLOTA / JEFE DE MANTENIMIENTO =====
    // Mecánica: vehículos, ITV, ITS, taller, informes flota (el almacén sanitario es de farmacia)
    UserRole.jefeMantenimiento: <AppModule>[
      AppModule.dashboard,
      AppModule.miPerfil,
      // Vehículos
      AppModule.vehiculos,
      AppModule.mantenimiento,
      AppModule.itv,
      AppModule.its,
      AppModule.documentacionVehiculos,
      AppModule.consumoKm,
      AppModule.historialAverias,
      AppModule.estadisticasFlota,
      // Taller
      AppModule.talleres,
      AppModule.ordenesReparacion,
      AppModule.historialReparaciones,
      AppModule.controlRepuestos,
      AppModule.repuestosTaller,
      AppModule.alertasMantenimiento,
      AppModule.proveedores,
      // Tablas (referencia)
      AppModule.centrosHospitalarios,
      AppModule.motivosTraslado,
      AppModule.tiposTraslado,
      AppModule.motivosCancelacion,
      AppModule.localidades,
      AppModule.provincias,
      AppModule.tiposVehiculo,
      AppModule.facultativos,
      AppModule.tiposPaciente,
      AppModule.protocolos,
      AppModule.categoriasVehiculos,
      AppModule.especialidades,
    ],

    // ===== RESPONSABLE DE FARMACIA Y MATERIAL =====
    // Almacén sanitario, dotación de vehículos (stock/plantillas) e ITS
    UserRole.responsableFarmacia: <AppModule>[
      AppModule.dashboard,
      AppModule.miPerfil,
      // Vehículos (consulta) y su dotación
      AppModule.vehiculos,
      AppModule.its,
      AppModule.stockEquipamiento,
      AppModule.plantillasEquipamiento,
      // Almacén
      AppModule.almacenDashboard,
      AppModule.almacenMovimientos,
      AppModule.almacenSolicitudes,
      AppModule.almacenOxigeno,
      AppModule.almacenControlFarmacia,
      AppModule.almacenChecklistProductos,
      AppModule.almacenProveedores,
      AppModule.almacenProductos,
    ],

    // ===== MECÁNICO =====
    // Mantenimiento + taller y repuestos de taller (el almacén sanitario es de farmacia)
    UserRole.mecanico: <AppModule>[
      AppModule.dashboard,
      AppModule.miPerfil,
      AppModule.mantenimiento,
      AppModule.itv,
      AppModule.historialAverias,
      AppModule.stockEquipamiento,
      // Taller
      AppModule.talleres,
      AppModule.ordenesReparacion,
      AppModule.historialReparaciones,
      AppModule.controlRepuestos,
      AppModule.repuestosTaller,
      AppModule.alertasMantenimiento,
      AppModule.proveedores,
    ],

    // ===== OPERADOR =====
    // Solo lectura
    UserRole.operador: <AppModule>[
      AppModule.dashboard,
      AppModule.miPerfil,
      // Solo lectura de algunos módulos básicos
      AppModule.personal,
      AppModule.vehiculos,
      AppModule.servicios,
    ],
  };
}
