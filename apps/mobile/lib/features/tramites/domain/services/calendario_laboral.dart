import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Calendario laboral de la empresa: lunes a viernes sin festivos
///
/// Mismas reglas que `fn_dias_laborables` en BD, para contar en local
/// mientras el usuario elige fechas.
class CalendarioLaboral {
  CalendarioLaboral(List<ExcepcionFestivoEntity> excepciones)
    : _fijos = <DateTime>{
        for (final ExcepcionFestivoEntity e in excepciones)
          if (_esFestivo(e) && !e.repetirAnualmente) _dia(e.fecha),
      },
      _anuales = <(int, int)>{
        for (final ExcepcionFestivoEntity e in excepciones)
          if (_esFestivo(e) && e.repetirAnualmente) (e.fecha.month, e.fecha.day),
      };

  /// Calendario sin festivos (mientras cargan o si fallan)
  CalendarioLaboral.vacio() : _fijos = const <DateTime>{}, _anuales = const <(int, int)>{};

  final Set<DateTime> _fijos;
  final Set<(int, int)> _anuales;

  static bool _esFestivo(ExcepcionFestivoEntity e) => e.activo && e.tipo.toUpperCase() == 'FESTIVO';

  static DateTime _dia(DateTime d) => DateTime(d.year, d.month, d.day);

  bool esFestivo(DateTime d) => _fijos.contains(_dia(d)) || _anuales.contains((d.month, d.day));

  bool esFinDeSemana(DateTime d) => d.weekday >= DateTime.saturday;

  bool esLaborable(DateTime d) => !esFinDeSemana(d) && !esFestivo(d);

  /// Días laborables entre dos fechas, ambas incluidas
  int diasLaborables(DateTime desde, DateTime hasta) {
    DateTime d = _dia(desde);
    final DateTime fin = _dia(hasta);
    int total = 0;
    while (!d.isAfter(fin)) {
      if (esLaborable(d)) total++;
      d = DateTime(d.year, d.month, d.day + 1);
    }
    return total;
  }

  /// Días entre dos fechas (ambas incluidas) según el cómputo del motivo.
  /// Mismas reglas que `fn_dias_computables` en BD
  int diasSegun(DateTime desde, DateTime hasta, ComputoDias computo) {
    if (!computo.esNaturales) return diasLaborables(desde, hasta);
    final int n = _dia(hasta).difference(_dia(desde)).inDays + 1;
    return n < 0 ? 0 : n;
  }
}
