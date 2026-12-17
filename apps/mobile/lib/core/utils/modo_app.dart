import 'package:flutter/material.dart';

/// Modos de trabajo de la app (multirol).
///
/// Un usuario puede tener varios roles (`usuarios.rol` + `usuario_roles`): cada
/// jefatura tiene su propio modo con su barra inferior. "Mi turno" está siempre.
enum ModoApp {
  operativo(
    etiqueta: 'Mi turno',
    resumen: 'Mi turno, servicios, vehículo y checklist',
    icono: Icons.medical_services_rounded,
    ruta: '/',
    roles: <String>{},
  ),
  jefePersonal(
    etiqueta: 'Jefe de Personal',
    resumen: 'Solicitudes, plantilla, cuadrante y fichajes',
    icono: Icons.groups_rounded,
    ruta: '/jefe-personal',
    roles: <String>{'admin', 'jefe_personal'},
  ),
  jefeMantenimiento(
    etiqueta: 'Jefe de Mantenimiento',
    resumen: 'Incidencias, flota, ITV/ITS y vencimientos',
    icono: Icons.build_circle_rounded,
    ruta: '/jefe-mantenimiento',
    roles: <String>{'admin', 'jefe_mantenimiento'},
  ),
  mecanico(
    etiqueta: 'Mecánico de Taller',
    resumen: 'Órdenes de reparación, repuestos y averías',
    icono: Icons.engineering_rounded,
    ruta: '/mecanico',
    roles: <String>{'admin', 'mecanico'},
  ),
  responsableFarmacia(
    etiqueta: 'Farmacia y Material',
    resumen: 'Solicitudes, almacén, caducidades e ITS',
    icono: Icons.medication_rounded,
    ruta: '/farmacia',
    roles: <String>{'admin', 'responsable_farmacia'},
  ),
  trafico(
    etiqueta: 'Tráfico',
    resumen: 'Traslados del día, flota en servicio e incidencias',
    icono: Icons.alt_route_rounded,
    ruta: '/trafico',
    roles: <String>{'admin', 'jefe_trafico', 'coordinador'},
  );

  const ModoApp({
    required this.etiqueta,
    required this.resumen,
    required this.icono,
    required this.ruta,
    required this.roles,
  });

  final String etiqueta;
  final String resumen;
  final IconData icono;

  /// Raíz del modo (primera pestaña de su barra inferior)
  final String ruta;

  /// Roles que dan acceso al modo (vacío = todos)
  final Set<String> roles;

  /// true si alguno de [rolesUsuario] da acceso a este modo
  bool permitidoPara(Iterable<String> rolesUsuario) {
    if (roles.isEmpty) {
      return true;
    }
    return rolesUsuario.any((String r) => roles.contains(r.trim().toLowerCase()));
  }

  /// Modos a los que puede entrar un usuario con [rolesUsuario], en orden
  static List<ModoApp> disponibles(Iterable<String> rolesUsuario) {
    return ModoApp.values.where((ModoApp m) => m.permitidoPara(rolesUsuario)).toList();
  }

  /// Modo al que pertenece una ruta (las de jefatura empiezan por su raíz)
  static ModoApp deRuta(String ruta) {
    for (final ModoApp m in ModoApp.values) {
      if (m != ModoApp.operativo && (ruta == m.ruta || ruta.startsWith('${m.ruta}/'))) {
        return m;
      }
    }
    return ModoApp.operativo;
  }
}
