/// Código Nacional (CN) de los medicamentos en España (AEMPS).
///
/// Son 6 cifras más un dígito de control; se guarda sin punto ("6524374") y se muestra como "652437.4".
/// El dígito de control es el de un EAN-13 formado por `847000` + las 6 cifras, que es como va en el
/// código de barras de la caja. Replica la función `fn_cn_valido` de Supabase.
class CodigoNacional {
  const CodigoNacional._();

  static final RegExp _noDigitos = RegExp(r'[^0-9]');

  /// Deja solo las cifras ("652437.4" → "6524374"); null si queda vacío
  static String? normalizar(String? texto) {
    final String limpio = (texto ?? '').replaceAll(_noDigitos, '');
    return limpio.isEmpty ? null : limpio;
  }

  /// Dígito de control de las 6 cifras del CN
  static int digitoControl(String seisCifras) {
    final String ean = '847000$seisCifras';
    int suma = 0;
    for (int i = 0; i < 12; i++) {
      suma += int.parse(ean[i]) * (i.isOdd ? 3 : 1);
    }
    return (10 - suma % 10) % 10;
  }

  /// true si [texto] (con o sin punto) es un CN de 7 cifras con el dígito de control correcto
  static bool esValido(String? texto) {
    final String? cn = normalizar(texto);
    if (cn == null || cn.length != 7) {
      return false;
    }
    return digitoControl(cn.substring(0, 6)) == int.parse(cn[6]);
  }

  /// Mensaje de error para un formulario (null si está vacío o es válido)
  static String? validar(String? texto) {
    final String? cn = normalizar(texto);
    if (cn == null) {
      return null;
    }
    if (cn.length != 7) {
      return 'El código nacional tiene 7 cifras (ej.: 652437.4)';
    }
    if (!esValido(cn)) {
      return 'El dígito de control no cuadra: revisa el número';
    }
    return null;
  }

  static final RegExp _soloCifras = RegExp(r'^[0-9.\s]+$');

  /// true si la búsqueda [query] es numérica (con o sin punto, al menos 3 cifras) y aparece en el CN [cn]
  static bool coincide(String? cn, String query) {
    if (!_soloCifras.hasMatch(query.trim())) {
      return false;
    }
    final String? cifras = normalizar(query);
    return cn != null && cifras != null && cifras.length >= 3 && cn.contains(cifras);
  }

  /// "6524374" → "652437.4" (si no tiene 7 cifras se devuelve tal cual)
  static String formatear(String cn) => cn.length == 7 ? '${cn.substring(0, 6)}.${cn[6]}' : cn;
}
