import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:intl/intl.dart';

import '../badges/app_badge_estado.dart';

/// Indicativo + matrícula: "A-12 · 1234ABC" (o solo la matrícula)
String etiquetaVehiculo(VehiculoEntity v) {
  final String? indicativo = (v.alias?.trim().isNotEmpty ?? false) ? v.alias : v.numeroInterno;
  final String matricula = v.matricula.toUpperCase();
  return (indicativo == null || indicativo.trim().isEmpty) ? matricula : '${indicativo.trim()} · $matricula';
}

/// Etiqueta de vehículo por ID
Map<String, String> etiquetasVehiculos(List<VehiculoEntity> vehiculos) => <String, String>{
  for (final VehiculoEntity v in vehiculos) v.id: etiquetaVehiculo(v),
};

/// Vehículos ordenados por etiqueta, con las bajas al final
List<VehiculoEntity> ordenarFlota(List<VehiculoEntity> vehiculos) {
  return List<VehiculoEntity>.of(vehiculos)..sort((VehiculoEntity a, VehiculoEntity b) {
    final int baja = (a.estado == VehiculoEstado.baja ? 1 : 0).compareTo(b.estado == VehiculoEstado.baja ? 1 : 0);
    return baja != 0 ? baja : etiquetaVehiculo(a).compareTo(etiquetaVehiculo(b));
  });
}

/// Badge del estado operativo del vehículo
AppBadgeEstilo estiloEstadoVehiculo(VehiculoEstado estado) {
  return switch (estado) {
    VehiculoEstado.activo => AppBadgeEstilo.ok('Operativo'),
    VehiculoEstado.mantenimiento => AppBadgeEstilo.aviso('Mantenimiento'),
    VehiculoEstado.reparacion => AppBadgeEstilo.aviso('En taller'),
    VehiculoEstado.baja => AppBadgeEstilo.error('De baja'),
  };
}

/// "hace 5 min", "hace 3 h", "hace 2 d"
String antiguedad(DateTime fecha, {DateTime? ahora}) {
  final Duration d = (ahora ?? DateTime.now()).difference(fecha.toLocal());
  if (d.inMinutes < 60) {
    return 'hace ${d.inMinutes.clamp(0, 59)} min';
  }
  if (d.inHours < 24) {
    return 'hace ${d.inHours} h';
  }
  return 'hace ${d.inDays} d';
}

/// "Hoy 06:50", "Ayer 19:40" o "6 dic 07:15"
String fechaCorta(DateTime f) {
  final DateTime l = f.toLocal();
  final DateTime hoy = DateTime.now();
  final DateTime dia = DateTime(l.year, l.month, l.day);
  final int dias = DateTime(hoy.year, hoy.month, hoy.day).difference(dia).inDays;
  final String hora = DateFormat('HH:mm').format(l);
  return switch (dias) {
    0 => 'Hoy $hora',
    1 => 'Ayer $hora',
    _ => '${DateFormat('d MMM', 'es').format(l)} $hora',
  };
}

/// Badge según los días que faltan para una fecha de vencimiento
AppBadgeEstilo estiloVencimiento(DateTime fecha) {
  final DateTime hoy = DateTime.now();
  final int dias = DateTime(
    fecha.year,
    fecha.month,
    fecha.day,
  ).difference(DateTime(hoy.year, hoy.month, hoy.day)).inDays;
  if (dias < 0) {
    return AppBadgeEstilo.error('Vencida');
  }
  if (dias <= 30) {
    return AppBadgeEstilo.aviso(dias == 0 ? 'Hoy' : 'En $dias días');
  }
  return AppBadgeEstilo.ok('Al día');
}
