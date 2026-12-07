/// Ids generados en el cliente.
///
/// Las altas que pueden reintentarse (cola offline del móvil) mandan su propio
/// UUID: si el primer envío llegó al servidor pero se perdió la respuesta, el
/// reintento choca con la clave primaria (23505) en vez de duplicar el registro.
class IdCliente {
  const IdCliente._();

  static final RegExp _uuid =
      RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$', caseSensitive: false);

  /// True si [id] es un UUID válido (se puede usar como clave primaria)
  static bool esValido(String? id) => id != null && _uuid.hasMatch(id);

  /// Quita `id` de [json] salvo que sea un UUID válido generado en el cliente
  static Map<String, dynamic> conservarSiValido(Map<String, dynamic> json) {
    if (!esValido(json['id'] as String?)) {
      json.remove('id');
    }
    return json;
  }
}
