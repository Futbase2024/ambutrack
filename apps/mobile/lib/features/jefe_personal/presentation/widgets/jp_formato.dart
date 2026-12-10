import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:intl/intl.dart';

import '../../../../core/widgets/badges/app_badge_estado.dart';

/// Formatos de texto del modo Jefe de Personal
abstract final class JpFormato {
  static final DateFormat _dia = DateFormat('dd/MM/yyyy');
  static final DateFormat _diaCorto = DateFormat('dd/MM');
  static final DateFormat _hora = DateFormat('HH:mm');
  static final DateFormat _diaLargo = DateFormat("EEEE d 'de' MMMM", 'es');

  static String dia(DateTime d) => _dia.format(d.toLocal());
  static String hora(DateTime d) => _hora.format(d.toLocal());
  static String diaHora(DateTime d) => '${_diaCorto.format(d.toLocal())} ${hora(d)}';

  static String diaLargo(DateTime d) {
    final String t = _diaLargo.format(d);
    return t.isEmpty ? t : '${t[0].toUpperCase()}${t.substring(1)}';
  }

  /// "12/01/2027" o "12/01/2027 – 15/01/2027"
  static String rango(DateTime ini, DateTime fin) {
    final String a = dia(ini);
    final String b = dia(fin);
    return a == b ? a : '$a – $b';
  }

  /// "1 h 05 min" / "45 min"
  static String minutos(int m) => m >= 60 ? '${m ~/ 60} h ${(m % 60).toString().padLeft(2, '0')} min' : '$m min';

  static String mayus(String? texto) => (texto ?? '').trim().toUpperCase();

  static AppBadgeEstilo badgeSolicitud(EstadoSolicitudPersonal e) => switch (e) {
        EstadoSolicitudPersonal.pendiente => AppBadgeEstilo.aviso('Pendiente'),
        EstadoSolicitudPersonal.aprobada => AppBadgeEstilo.ok('Aprobada'),
        EstadoSolicitudPersonal.rechazada => AppBadgeEstilo.error('Rechazada'),
      };

  static AppBadgeEstilo badgePersonal(EstadoPersonalHoy e) => switch (e) {
        EstadoPersonalHoy.enTurno => AppBadgeEstilo.ok('En turno'),
        EstadoPersonalHoy.ausente => AppBadgeEstilo.aviso('Ausente'),
        EstadoPersonalHoy.libre => AppBadgeEstilo.neutro('Libre'),
      };

  static String etiquetaPersonal(EstadoPersonalHoy e) => switch (e) {
        EstadoPersonalHoy.enTurno => 'En turno',
        EstadoPersonalHoy.ausente => 'Ausente',
        EstadoPersonalHoy.libre => 'Libre',
      };
}
