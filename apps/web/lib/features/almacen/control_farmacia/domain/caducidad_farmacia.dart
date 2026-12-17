/// Situación de una caducidad respecto a hoy
enum EstadoCaducidad {
  /// Ya pasó el mes de caducidad
  caducada,

  /// Caduca este mes
  esteMes,

  /// Caduca en los próximos 3 meses
  proxima,

  /// Más adelante
  vigente,
}

/// Fechas de caducidad de la hoja de farmacia: se escriben como mes/año ("12/26")
/// y se guardan como el último día de ese mes.
class CaducidadFarmacia {
  const CaducidadFarmacia._();

  static final RegExp _patron = RegExp(r'^(\d{1,2})\s*[/\-.]\s*(\d{2}|\d{4})$');

  /// "12/26", "12-2026" o "1/27" → último día del mes. Null si no es una fecha válida.
  static DateTime? leer(String texto) {
    final RegExpMatch? m = _patron.firstMatch(texto.trim());
    if (m == null) {
      return null;
    }
    final int mes = int.parse(m.group(1)!);
    final String a = m.group(2)!;
    final int anio = a.length == 2 ? 2000 + int.parse(a) : int.parse(a);
    if (mes < 1 || mes > 12 || anio < 2000 || anio > 2099) {
      return null;
    }
    return DateTime(anio, mes + 1, 0);
  }

  /// Lista separada por comas o espacios. Null si alguna fecha no es válida.
  static List<DateTime>? leerLista(String texto) {
    final List<String> partes = texto
        .split(RegExp(r'[,;\s]+'))
        .map((String p) => p.trim())
        .where((String p) => p.isNotEmpty)
        .toList();
    final List<DateTime> fechas = <DateTime>[];
    for (final String p in partes) {
      final DateTime? d = leer(p);
      if (d == null) {
        return null;
      }
      fechas.add(d);
    }
    return ordenar(fechas);
  }

  /// Sin repetidas y de la más cercana a la más lejana
  static List<DateTime> ordenar(Iterable<DateTime> fechas) {
    final Set<DateTime> unicas = fechas.map((DateTime d) => DateTime(d.year, d.month + 1, 0)).toSet();
    return unicas.toList()..sort();
  }

  /// 2026-12-31 → "12/26"
  static String formato(DateTime d) => '${d.month}/${(d.year % 100).toString().padLeft(2, '0')}';

  static String formatoLista(List<DateTime> fechas) => fechas.map(formato).join(', ');

  static EstadoCaducidad estado(DateTime fecha, {DateTime? hoy}) {
    final DateTime h = hoy ?? DateTime.now();
    final DateTime dia = DateTime(h.year, h.month, h.day);
    if (fecha.isBefore(dia)) {
      return EstadoCaducidad.caducada;
    }
    if (fecha.year == dia.year && fecha.month == dia.month) {
      return EstadoCaducidad.esteMes;
    }
    final DateTime limite = DateTime(dia.year, dia.month + 4, 0);
    return fecha.isAfter(limite) ? EstadoCaducidad.vigente : EstadoCaducidad.proxima;
  }

  /// La situación más urgente de una lista de fechas (null si no hay fechas)
  static EstadoCaducidad? peor(List<DateTime> fechas, {DateTime? hoy}) {
    if (fechas.isEmpty) {
      return null;
    }
    return fechas
        .map((DateTime d) => estado(d, hoy: hoy))
        .reduce((EstadoCaducidad a, EstadoCaducidad b) => a.index <= b.index ? a : b);
  }
}
