/// Coincidencia del texto escrito en la fila de filtros con el valor de una celda.
///
/// - Texto: "contiene", sin distinguir mayúsculas ni acentos (`garcia` → "García").
/// - Números: `30`, `>30`, `>=65`, `<18`, `<=5`, `=26`, rangos `20-40`.
/// - Fechas dd/mm/aaaa: `2026`, `11/2026`, `23/11/2026` (contiene), `>01/11/2026`,
///   rangos `01/11/2026-15/11/2026` o `01/11-15/11` (año actual).
///
/// - Teléfonos/documentos: con 4+ dígitos se ignoran espacios y guiones.
///
/// Si el valor de la celda no es número/fecha, los operadores se buscan como texto.
abstract final class GestionTextFilter {
  static final RegExp _comparacion = RegExp(r'^(>=|<=|>|<|=)\s*(.+)$');
  static final RegExp _fecha = RegExp(r'^(\d{1,2})/(\d{1,2})/(\d{4})');
  static final RegExp _fechaSinAnio = RegExp(r'^(\d{1,2})/(\d{1,2})$');
  static final RegExp _numero = RegExp(r'^-?[\d.]*,?\d+$|^-?\d+(\.\d+)?$');

  /// ¿[value] cumple el filtro [query]? Un filtro vacío acepta todo.
  static bool matches(String value, String query) {
    final String q = query.trim();
    if (q.isEmpty) {
      return true;
    }
    final bool? comparado = _comparar(value.trim(), q);
    if (comparado ?? false) {
      return true;
    }
    // "600-123" en un teléfono no es un rango: también se busca por dígitos
    return (comparado == null && normalize(value).contains(normalize(q))) || _contieneDigitos(value, q);
  }

  static final RegExp _noDigito = RegExp(r'\D');
  static final RegExp _soloDigitos = RegExp(r'^[\d\s.\-/]+$');

  /// 4+ dígitos: compara sin espacios/guiones ("6074497" encuentra "607 44 97 44")
  static bool _contieneDigitos(String value, String q) {
    if (!_soloDigitos.hasMatch(q)) {
      return false;
    }
    final String dq = q.replaceAll(_noDigito, '');
    return dq.length >= 4 && value.replaceAll(_noDigito, '').contains(dq);
  }

  /// Minúsculas y sin acentos
  static String normalize(String s) {
    const String con = 'áàäâãéèëêíìïîóòöôõúùüûç';
    const String sin = 'aaaaaeeeeiiiiooooouuuuc';
    final StringBuffer b = StringBuffer();
    for (final int r in s.toLowerCase().runes) {
      final String c = String.fromCharCode(r);
      final int i = con.indexOf(c);
      b.write(i >= 0 ? sin[i] : c);
    }
    return b.toString();
  }

  /// Resultado de una comparación numérica/fecha, o null si no aplica
  static bool? _comparar(String value, String q) {
    final RegExpMatch? op = _comparacion.firstMatch(q);
    if (op != null) {
      final int? c = _compare(value, op.group(2)!.trim());
      if (c == null) {
        return null;
      }
      switch (op.group(1)) {
        case '>':
          return c > 0;
        case '>=':
          return c >= 0;
        case '<':
          return c < 0;
        case '<=':
          return c <= 0;
        default:
          return c == 0;
      }
    }
    // Rango "a-b" (admite espacios); el guion inicial sería un negativo
    final int guion = q.indexOf('-', 1);
    if (guion > 0) {
      final int? desde = _compare(value, q.substring(0, guion).trim());
      final int? hasta = _compare(value, q.substring(guion + 1).trim());
      if (desde != null && hasta != null) {
        return desde >= 0 && hasta <= 0;
      }
    }
    return null;
  }

  /// Compara [value] con [operand] como fecha o número (null si no son comparables)
  static int? _compare(String value, String operand) {
    final DateTime? fv = parseFecha(value);
    final DateTime? fo = parseFecha(operand) ?? _parseDiaMes(operand);
    if (fv != null && fo != null) {
      return fv.compareTo(fo);
    }
    final double? nv = parseNumero(value);
    final double? no = parseNumero(operand);
    if (nv != null && no != null) {
      return nv.compareTo(no);
    }
    return null;
  }

  /// "23/11/2026" (con o sin hora detrás) → fecha
  static DateTime? parseFecha(String s) {
    final RegExpMatch? m = _fecha.firstMatch(s.trim());
    if (m == null) {
      return null;
    }
    return DateTime(int.parse(m.group(3)!), int.parse(m.group(2)!), int.parse(m.group(1)!));
  }

  /// "15/11" → fecha del año actual (solo para lo escrito en el filtro)
  static DateTime? _parseDiaMes(String s) {
    final RegExpMatch? m = _fechaSinAnio.firstMatch(s.trim());
    if (m == null) {
      return null;
    }
    return DateTime(DateTime.now().year, int.parse(m.group(2)!), int.parse(m.group(1)!));
  }

  /// "26", "1.234,5", "12.5", "30 €", "45 km" → número
  static double? parseNumero(String s) {
    final String t = s.trim().split(RegExp(r'\s+')).first;
    if (!_numero.hasMatch(t)) {
      return null;
    }
    final String n = t.contains(',') ? t.replaceAll('.', '').replaceAll(',', '.') : t;
    return double.tryParse(n);
  }
}
