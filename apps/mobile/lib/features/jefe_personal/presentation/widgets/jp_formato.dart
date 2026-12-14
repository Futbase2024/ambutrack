import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:intl/intl.dart';

/// Formatos de texto del modo Jefe de Personal
abstract final class JpFormato {
  static final DateFormat _dia = DateFormat('dd/MM/yyyy');
  static final DateFormat _diaCorto = DateFormat('dd/MM');
  static final DateFormat _hora = DateFormat('HH:mm');
  static final DateFormat _diaLargo = DateFormat("EEEE d 'de' MMMM", 'es');
  static final DateFormat _fechaCompleta = DateFormat("EEEE, d 'de' MMMM 'de' y", 'es');
  static final DateFormat _diaMes = DateFormat('d MMM', 'es');
  static final DateFormat _diaSemana = DateFormat('EEE', 'es');

  static String dia(DateTime d) => _dia.format(d.toLocal());

  /// Baja sin fecha de fin (se guarda con [AusenciaEntity.fechaFinIndefinida])
  static bool _hastaElAlta(DateTime fin) => fin.year >= AusenciaEntity.fechaFinIndefinida.year;
  static String hora(DateTime d) => _hora.format(d.toLocal());
  static String diaHora(DateTime d) => '${_diaCorto.format(d.toLocal())} ${hora(d)}';

  static String diaLargo(DateTime d) => _capitalizar(_diaLargo.format(d));

  /// "Miércoles, 9 de diciembre de 2026"
  static String fechaCompleta(DateTime d) => _capitalizar(_fechaCompleta.format(d));

  /// "9 dic"
  static String diaMes(DateTime d) => _diaMes.format(d.toLocal()).replaceAll('.', '');

  /// "Mié"
  static String diaSemana(DateTime d) => _capitalizar(_diaSemana.format(d).replaceAll('.', ''));

  /// "22–26 dic", "30 dic – 2 ene" o "12 dic"
  static String rangoCorto(DateTime ini, DateTime fin) {
    if (_hastaElAlta(fin)) {
      return 'desde ${diaMes(ini)} · hasta el alta';
    }
    final DateTime a = ini.toLocal();
    final DateTime b = fin.toLocal();
    if (a.year == b.year && a.month == b.month) {
      return a.day == b.day ? diaMes(a) : '${a.day}–${diaMes(b)}';
    }
    return '${diaMes(a)} – ${diaMes(b)}';
  }

  /// "8h 02m"
  static String duracion(Duration d) => '${d.inHours}h ${(d.inMinutes % 60).toString().padLeft(2, '0')}m';

  /// "Buenos días" / "Buenas tardes" / "Buenas noches"
  static String saludo(DateTime d) =>
      d.hour >= 6 && d.hour < 14 ? 'Buenos días' : (d.hour >= 14 && d.hour < 21 ? 'Buenas tardes' : 'Buenas noches');

  static String _capitalizar(String t) => t.isEmpty ? t : '${t[0].toUpperCase()}${t.substring(1)}';

  /// "12/01/2027" o "12/01/2027 – 15/01/2027"
  static String rango(DateTime ini, DateTime fin) {
    if (_hastaElAlta(fin)) {
      return 'desde ${dia(ini)} · hasta el alta';
    }
    final String a = dia(ini);
    final String b = dia(fin);
    return a == b ? a : '$a – $b';
  }

  /// "1 h 05 min" / "45 min"
  static String minutos(int m) => m >= 60 ? '${m ~/ 60} h ${(m % 60).toString().padLeft(2, '0')} min' : '$m min';

  static String mayus(String? texto) => (texto ?? '').trim().toUpperCase();

  static String etiquetaPersonal(EstadoPersonalHoy e) => switch (e) {
    EstadoPersonalHoy.enTurno => 'En turno',
    EstadoPersonalHoy.ausente => 'Ausente',
    EstadoPersonalHoy.libre => 'Libre',
  };
}
