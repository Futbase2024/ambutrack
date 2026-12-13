import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Turnos del propio trabajador (consulta)
abstract class MiCuadranteRepository {
  /// Turnos activos de [idPersonal] que empiezan a partir de [desde]
  Future<List<TurnoEntity>> getMisTurnos(String idPersonal, {required DateTime desde});
}
