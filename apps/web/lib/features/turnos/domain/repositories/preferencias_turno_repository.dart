import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Preferencias de turno del personal
abstract class PreferenciasTurnoRepository {
  Future<List<PreferenciaTurnoEntity>> getAll();

  Future<PreferenciaTurnoEntity?> getByPersonal(String personalId);

  Future<PreferenciaTurnoEntity> save(PreferenciaTurnoEntity preferencia);

  Future<void> deleteByPersonal(String personalId);
}
