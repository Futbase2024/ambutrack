import 'package:intl/intl.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Formatos de fecha/hora de un traslado (antes repetidos en cada pantalla)
class TrasladoFormato {
  const TrasladoFormato._();

  static final DateFormat _fecha = DateFormat('dd/MM/yyyy');
  static final DateFormat _hora = DateFormat('HH:mm');
  static final DateFormat _fechaHora = DateFormat('dd/MM/yyyy HH:mm');

  static String fecha(TrasladoEntity t) => t.fecha != null ? _fecha.format(t.fecha!) : '--/--/----';

  static String hora(TrasladoEntity t) => t.horaProgramada != null ? _hora.format(t.horaProgramada!) : '--:--';

  static String fechaYHora(TrasladoEntity t) => '${fecha(t)} - ${hora(t)}';

  static String fechaHora(DateTime d) => _fechaHora.format(d);

  /// "en 12 min", "hace 5 min" o null si no hay hora o es otro día
  static String? relativa(TrasladoEntity t, {DateTime? ahora}) {
    final DateTime? h = t.horaProgramada;
    if (h == null) return null;
    final DateTime now = ahora ?? DateTime.now();
    final DateTime base = t.fecha ?? now;
    final DateTime cita = DateTime(base.year, base.month, base.day, h.hour, h.minute);
    final Duration diff = cita.difference(now);
    if (diff.inHours.abs() >= 12) return null;
    final int min = diff.inMinutes.abs();
    final String texto = min >= 60 ? '${min ~/ 60} h ${min % 60} min' : '$min min';
    return diff.isNegative ? 'hace $texto' : 'en $texto';
  }
}
