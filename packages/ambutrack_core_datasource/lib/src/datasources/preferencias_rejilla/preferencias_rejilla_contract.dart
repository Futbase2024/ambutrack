import 'entities/preferencia_rejilla_entity.dart';

/// Preferencias de rejillas del usuario autenticado (tabla `user_grid_preferences`)
abstract class PreferenciasRejillaDataSource {
  /// Preferencias de [gridKey] (null si el usuario no tiene ninguna guardada)
  Future<PreferenciaRejillaEntity?> get(String gridKey);

  /// Crea o reemplaza las preferencias de la rejilla
  Future<void> save(PreferenciaRejillaEntity preferencia);

  /// Borra las preferencias de [gridKey] (vuelve a la configuración por defecto)
  Future<void> delete(String gridKey);
}
