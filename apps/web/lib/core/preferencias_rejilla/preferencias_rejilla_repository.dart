import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Preferencias de rejillas del usuario autenticado
abstract class PreferenciasRejillaRepository {
  Future<PreferenciaRejillaEntity?> get(String gridKey);

  Future<void> save(PreferenciaRejillaEntity preferencia);

  Future<void> delete(String gridKey);
}
