import 'package:intl/intl.dart';

import '../../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../domain/parte_turno.dart';

/// Formatos de texto de los partes diarios
abstract final class ParteFormato {
  /// "142.380 km"
  static String km(int? km) => km == null ? '—' : '${NumberFormat.decimalPattern('es').format(km)} km';

  /// "8 dic"
  static String diaCorto(DateTime d) => DateFormat('d MMM', 'es').format(d).replaceAll('.', '');

  /// "Lunes 7 dic 2026"
  static String diaLargo(DateTime d) {
    final String s = DateFormat('EEEE d MMM y', 'es').format(d).replaceAll('.', '');
    return s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
  }

  /// "6 servicios" / "1 servicio"
  static String servicios(int n) => n == 1 ? '1 servicio' : '$n servicios';

  /// Pendiente (turno abierto), Enviado (cerrado) o Rechazado
  static AppBadgeEstilo estado(ParteTurno parte) {
    if (parte.rechazado) {
      return AppBadgeEstilo.error('Rechazado');
    }
    return parte.enviado ? AppBadgeEstilo.ok('Enviado') : AppBadgeEstilo.aviso('Pendiente');
  }

  /// Query del detalle del día: "2026-12-08"
  static String fechaQuery(DateTime d) => DateFormat('yyyy-MM-dd').format(d);
}
