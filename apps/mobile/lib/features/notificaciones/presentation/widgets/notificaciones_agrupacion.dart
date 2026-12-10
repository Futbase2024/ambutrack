import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:intl/intl.dart';

/// Sección temporal de la lista de notificaciones
enum SeccionNotificaciones {
  hoy('Hoy'),
  ayer('Ayer'),
  anteriores('Anteriores');

  const SeccionNotificaciones(this.etiqueta);

  final String etiqueta;

  static SeccionNotificaciones de(DateTime fecha, DateTime ahora) {
    final int dias = _dia(ahora).difference(_dia(fecha.toLocal())).inDays;
    if (dias <= 0) return hoy;
    if (dias == 1) return ayer;
    return anteriores;
  }
}

/// Grupo de notificaciones de una misma sección (en el orden recibido)
class GrupoNotificaciones {
  const GrupoNotificaciones(this.seccion, this.notificaciones);

  final SeccionNotificaciones seccion;
  final List<NotificacionEntity> notificaciones;
}

/// Agrupa en Hoy / Ayer / Anteriores, omitiendo las secciones vacías
List<GrupoNotificaciones> agruparNotificaciones(List<NotificacionEntity> notificaciones, {DateTime? ahora}) {
  final DateTime ref = ahora ?? DateTime.now();
  final Map<SeccionNotificaciones, List<NotificacionEntity>> mapa = <SeccionNotificaciones, List<NotificacionEntity>>{};
  for (final NotificacionEntity n in notificaciones) {
    mapa.putIfAbsent(SeccionNotificaciones.de(n.createdAt, ref), () => <NotificacionEntity>[]).add(n);
  }
  return <GrupoNotificaciones>[
    for (final SeccionNotificaciones s in SeccionNotificaciones.values)
      if (mapa[s] != null) GrupoNotificaciones(s, mapa[s]!),
  ];
}

/// "Ahora mismo", "Hace 5 min", "Hace 2 h", "Ayer, 17:40", "6 dic", "6 dic 2025"
String horaRelativaNotificacion(DateTime fecha, {DateTime? ahora}) {
  final DateTime ref = ahora ?? DateTime.now();
  final DateTime local = fecha.toLocal();
  final Duration diferencia = ref.difference(local);
  final SeccionNotificaciones seccion = SeccionNotificaciones.de(local, ref);

  if (seccion == SeccionNotificaciones.hoy) {
    if (diferencia.inMinutes < 1) return 'Ahora mismo';
    if (diferencia.inHours < 1) return 'Hace ${diferencia.inMinutes} min';
    return 'Hace ${diferencia.inHours} h';
  }
  if (seccion == SeccionNotificaciones.ayer) {
    return 'Ayer, ${DateFormat('HH:mm').format(local)}';
  }
  final String patron = local.year == ref.year ? 'd MMM' : 'd MMM yyyy';
  return DateFormat(patron, 'es').format(local).replaceAll('.', '');
}

DateTime _dia(DateTime f) => DateTime(f.year, f.month, f.day);
