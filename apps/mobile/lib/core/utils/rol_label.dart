/// Traduce el código de rol de la tabla `usuarios` a un nombre de puesto legible.
///
/// Devuelve null si el rol viene vacío; los roles desconocidos se formatean
/// sustituyendo guiones bajos por espacios y capitalizando cada palabra.
String? rolLabel(String? rol) {
  final String? codigo = rol?.trim().toLowerCase();
  if (codigo == null || codigo.isEmpty) {
    return null;
  }
  return switch (codigo) {
    'tecnico' || 'tes' => 'Técnico en Emergencias Sanitarias',
    'conductor' => 'Conductor de Ambulancia',
    'admin' || 'administrador' => 'Administrador',
    'enfermero' => 'Enfermero/a',
    'medico' => 'Médico/a',
    'jefe_mantenimiento' => 'Jefe de Mantenimiento',
    'mecanico' => 'Mecánico de Taller',
    'responsable_farmacia' => 'Responsable de Farmacia y Material',
    'jefe_trafico' => 'Jefe de Tráfico',
    'jefe_personal' => 'Jefe de Personal',
    'coordinador' => 'Coordinador/a',
    'operador' => 'Operador/a',
    'sanitario' => 'Sanitario/a',
    'administrativo' => 'Administrativo/a',
    _ =>
      codigo
          .split('_')
          .where((String parte) => parte.isNotEmpty)
          .map((String parte) => '${parte[0].toUpperCase()}${parte.substring(1)}')
          .join(' '),
  };
}

/// Roles de oficina/jefatura que inician turno sin vehículo (fichaje simple)
const Set<String> _rolesSinVehiculo = <String>{
  'admin',
  'administrador',
  'jefe_mantenimiento',
  'mecanico',
  'responsable_farmacia',
  'jefe_personal',
  'jefe_trafico',
  'coordinador',
  'operador',
  'administrativo',
};

/// Palabras clave de categorías de personal que van en ambulancia
const List<String> _categoriasOperativas = <String>[
  'tecnico',
  'tes',
  'conductor',
  'enfermer',
  'medic',
  'sanitari',
  'ambulancia',
];

/// Minúsculas y sin tildes, para comparar categorías escritas a mano
String _normalizar(String texto) {
  const Map<String, String> tildes = <String, String>{'á': 'a', 'é': 'e', 'í': 'i', 'ó': 'o', 'ú': 'u', 'ü': 'u'};
  return texto.trim().toLowerCase().split('').map((String c) => tildes[c] ?? c).join();
}

/// true si la categoría de la ficha de personal es de puesto en ambulancia
bool categoriaOperativa(String? categoria) {
  final List<String> palabras = _normalizar(categoria ?? '').split(RegExp(r'[^a-z]+'));
  return palabras.any((String p) => _categoriasOperativas.any(p.startsWith));
}

/// true si el usuario ficha entrada sin vehículo, km, checklist ni material.
///
/// Manda la categoría de la ficha de personal: un TES/conductor/sanitario pasa
/// por el asistente completo aunque su rol de usuario sea de oficina (ej. admin).
///
/// Con multirol basta con que **todos** sus roles sean de oficina: si alguno es
/// de ambulancia (conductor, técnico, sanitario) pasa por el asistente completo.
bool rolFichaSinVehiculo(Iterable<String> roles, {String? categoria}) {
  if (categoriaOperativa(categoria)) {
    return false;
  }
  final List<String> normalizados = _normalizarRoles(roles);
  return normalizados.isNotEmpty && normalizados.every(_rolesSinVehiculo.contains);
}

/// true si el usuario solo tiene roles de oficina (no va en ambulancia).
///
/// Se usa para adaptar el modo operativo: sin pestañas de servicios ni vehículo.
bool rolesSoloOficina(Iterable<String> roles, {String? categoria}) => rolFichaSinVehiculo(roles, categoria: categoria);

/// true si alguno de [roles] está en [permitidos]
bool tieneAlgunRol(Iterable<String> roles, Set<String> permitidos) => _normalizarRoles(roles).any(permitidos.contains);

List<String> _normalizarRoles(Iterable<String> roles) =>
    roles.map((String r) => r.trim().toLowerCase()).where((String r) => r.isNotEmpty).toList();

/// Roles que pueden gestionar incidencias de vehículo (cambiar estado, anotar solución)
const Set<String> _rolesGestionIncidencias = <String>{
  'admin',
  'administrador',
  'jefe_mantenimiento',
  'mecanico',
  'jefe_trafico',
};

bool rolGestionaIncidencias(Iterable<String> roles) => tieneAlgunRol(roles, _rolesGestionIncidencias);
