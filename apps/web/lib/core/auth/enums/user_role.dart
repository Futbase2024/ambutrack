/// Roles de usuario en AmbuTrack
///
/// Define los 11 roles disponibles en el sistema.
/// Debe coincidir con la tabla 'roles' de la base de datos.
/// Cada rol tiene permisos específicos para acceder a módulos de la aplicación
/// (detalle en `RolePermissions` y `CrudPermissions`; multirol = unión de roles).
enum UserRole {
  /// Acceso total al sistema
  /// - Todos los módulos disponibles
  /// - Puede gestionar usuarios y roles
  admin('admin', 'Administrador', 'Acceso total al sistema'),

  /// Gestión de RRHH, turnos, ausencias y vacaciones
  /// - Módulos: personal (y submódulos), turnos, cuadrantes, tablas, informes de personal
  ///   y control horario, incidencias; administración (usuarios: altas de personal operativo;
  ///   permisos, auditorías y configuración general en consulta)
  jefePersonal('jefe_personal', 'Jefe de Personal', 'Gestión RRHH y turnos'),

  /// Operaciones, servicios y vehículos
  /// - Módulos: servicios, personal (consulta), flota, cuadrantes, dotaciones, bases, taller,
  ///   tablas, informes de servicios/flota, contratos, incidencias; administración en consulta
  jefeTrafic('jefe_trafico', 'Jefe de Tráfico', 'Operaciones y servicios'),

  /// Supervisión operativa e incidencias
  /// - Módulos: servicios, vehículos y geolocalización (consulta), cuadrantes, tablas,
  ///   incidencias; administración (usuarios, permisos, auditorías, configuración) en consulta
  coordinador('coordinador', 'Coordinador', 'Supervisión operativa'),

  /// Gestión documental y contratos
  /// - Módulos: contratos, documentación (personal y vehículos), personal y vehículos
  ///   (consulta), incidencias
  administrativo('administrativo', 'Administrativo', 'Gestión documental'),

  /// Conductor: trabaja en la app móvil
  /// - Web: ningún módulo; si solo tiene roles operativos ve `/usa-app-movil`
  conductor('conductor', 'Conductor', 'Trabaja en la app móvil'),

  /// Sanitario (TES): trabaja en la app móvil
  /// - Web: ningún módulo; si solo tiene roles operativos ve `/usa-app-movil`
  sanitario('sanitario', 'TES (Técnico en Emergencias Sanitarias)', 'Trabaja en la app móvil'),

  /// Mecánico de taller: órdenes de reparación, averías y mantenimiento
  /// - Módulos: mantenimiento, itv, averías, stock/equipamiento, taller y repuestos de taller
  ///   (el almacén sanitario es del responsable de farmacia)
  mecanico('mecanico', 'Mecánico', 'Taller y mantenimiento de vehículos'),

  /// Gestión de flota y mantenimiento
  /// - Módulos: vehículos, mantenimiento, itv, its, documentación, consumo, averías,
  ///   estadísticas de flota, taller y repuestos de taller, tablas
  jefeMantenimiento('jefe_mantenimiento', 'Jefe de Mantenimiento', 'Gestión de flota y mantenimiento'),

  /// Almacén sanitario: stock, lotes, caducidades, electromedicina, dotación de vehículos e ITS
  /// - Módulos: almacén, stock/equipamiento, plantillas de equipamiento, its
  responsableFarmacia(
    'responsable_farmacia',
    'Responsable de Farmacia y Material',
    'Almacén sanitario, dotación de vehículos e ITS',
  ),

  /// Solo lectura
  /// - Módulos: personal, vehículos y servicios en consulta
  operador('operador', 'Operador', 'Solo lectura');

  const UserRole(this.value, this.label, this.description);

  /// Valor del rol (usado en base de datos)
  final String value;

  /// Etiqueta del rol (UI)
  final String label;

  /// Descripción del rol
  final String description;

  /// Crea un UserRole desde un string
  static UserRole fromString(String? value) {
    if (value == null || value.isEmpty) {
      return UserRole.operador; // Rol por defecto
    }

    return UserRole.values.firstWhere(
      (UserRole role) => role.value == value.toLowerCase(),
      orElse: () => UserRole.operador,
    );
  }

  /// Verifica si el rol es de administración
  bool get isAdmin => this == UserRole.admin;

  /// Verifica si el rol es de gestión
  /// (admin, jefe_personal, jefe_trafico, jefe_mantenimiento, responsable_farmacia)
  bool get isManager =>
      this == UserRole.admin ||
      this == UserRole.jefePersonal ||
      this == UserRole.jefeTrafic ||
      this == UserRole.jefeMantenimiento ||
      this == UserRole.responsableFarmacia;

  /// Verifica si el rol es operativo (conductor, sanitario)
  bool get isOperative => this == UserRole.conductor || this == UserRole.sanitario;

  /// Verifica si el rol es de solo lectura
  bool get isReadOnly => this == UserRole.operador;

  @override
  String toString() => value;
}
