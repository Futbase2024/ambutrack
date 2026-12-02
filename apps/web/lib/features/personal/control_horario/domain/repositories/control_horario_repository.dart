import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Repositorio de la auditoría del control horario (acciones inmutables)
abstract class ControlHorarioRepository {
  Future<List<ControlHorarioAccionEntity>> getAcciones({required DateTime desde, required DateTime hasta});

  Future<ControlHorarioAccionEntity> registrarAccion(ControlHorarioAccionEntity accion);
}
