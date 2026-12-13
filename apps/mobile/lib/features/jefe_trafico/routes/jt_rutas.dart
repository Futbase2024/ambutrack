/// Rutas del modo Tráfico (constantes compartidas por páginas y router)
abstract final class JtRutas {
  static const String inicio = '/trafico';
  static const String traslados = '/trafico/traslados';
  static const String flota = '/trafico/flota';
  static const String incidencias = '/trafico/incidencias';
  static const String perfil = '/trafico/perfil';

  /// Ficha de un traslado (pantalla completa)
  static String traslado(String id) => '$traslados/$id';
}
