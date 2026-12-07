import 'entities/preferencia_turno_entity.dart';

/// Preferencias de turno del personal (tabla `tpreferencias_turno_personal`)
abstract class PreferenciasTurnoDataSource {
  /// Todas las visibles para el usuario (RLS)
  Future<List<PreferenciaTurnoEntity>> getAll();

  /// Preferencias de un empleado (null si no tiene)
  Future<PreferenciaTurnoEntity?> getByPersonal(String personalId);

  /// Crea o reemplaza las preferencias del empleado (una por empleado)
  Future<PreferenciaTurnoEntity> save(PreferenciaTurnoEntity preferencia);

  /// Borra las preferencias del empleado
  Future<void> deleteByPersonal(String personalId);
}
