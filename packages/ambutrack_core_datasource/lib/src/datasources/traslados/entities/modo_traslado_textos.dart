/// Textos del modo de traslado (`servicios/traslados.modo_traslado`) y de los
/// acompañantes, compartidos por web y móvil.
class ModoTrasladoTextos {
  const ModoTrasladoTextos._();

  /// Valores válidos (CHECK en BD) → etiqueta legible
  static const Map<String, String> etiquetas = <String, String>{
    'sentado': 'Sentado',
    'silla_ruedas': 'Silla de ruedas',
    'silla_electrica': 'Silla eléctrica',
    'camilla': 'Camilla',
    'camilla_palas': 'Camilla de palas',
    'otros': 'Otros',
  };

  /// Etiqueta del modo; si falta, se deduce de los booleanos antiguos
  static String etiqueta(String? modo, {bool camilla = false, bool silla = false}) {
    final String? texto = etiquetas[modo];
    if (texto != null) return texto;
    if (camilla) return 'Camilla';
    if (silla) return 'Silla de ruedas';
    return 'Sentado';
  }

  /// "Sin acompañante" / "1 acompañante" / "2 acompañantes"
  static String acompanantes(int n) {
    if (n <= 0) return 'Sin acompañante';
    return n == 1 ? '1 acompañante' : '$n acompañantes';
  }
}
