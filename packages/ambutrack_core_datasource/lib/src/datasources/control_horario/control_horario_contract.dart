import 'entities/control_horario_accion_entity.dart';

/// Contrato del datasource de auditoría del control horario.
///
/// Las acciones son inmutables: solo se consultan y se añaden.
abstract class ControlHorarioDataSource {
  /// Acciones cuyas jornadas están entre [desde] y [hasta] (ambos incluidos)
  Future<List<ControlHorarioAccionEntity>> getByRango({required DateTime desde, required DateTime hasta});

  /// Registra una acción y la devuelve tal como quedó en BD
  Future<ControlHorarioAccionEntity> registrar(ControlHorarioAccionEntity accion);
}
