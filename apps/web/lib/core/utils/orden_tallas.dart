/// Orden lógico de tallas de vestuario.
///
/// Las tallas numéricas (38, 40, 42…) van primero, de menor a mayor.
/// Después las de letra por tamaño (XS, S/P, M, L/G, XL, XXL…).
/// Lo que no se reconoce va al final, en orden alfabético.
library;

const Map<String, int> _rangoLetra = <String, int>{
  'XXS': 0,
  'XS': 1,
  'S': 2,
  'P': 2,
  'M': 3,
  'L': 4,
  'G': 4,
  'XL': 5,
  'XXL': 6,
  '2XL': 6,
  'XXXL': 7,
  '3XL': 7,
  'XXXXL': 8,
  '4XL': 8,
};

/// Clave de ordenación de una talla (comparable como texto).
String claveOrdenTalla(String talla) {
  final String t = talla.trim().toUpperCase();
  final int? numero = int.tryParse(t);
  if (numero != null) {
    return '0${numero.toString().padLeft(5, '0')}';
  }
  final String base = t.split(RegExp(r'[\s(]')).first;
  final int? rango = _rangoLetra[base];
  if (rango != null) {
    return '1${rango.toString().padLeft(2, '0')}$t';
  }
  return '2$t';
}

/// Comparador de tallas para `List.sort`.
int compararTallas(String a, String b) => claveOrdenTalla(a).compareTo(claveOrdenTalla(b));
