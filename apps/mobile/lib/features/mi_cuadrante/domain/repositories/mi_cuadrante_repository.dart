import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Turnos, fichajes y ausencias del propio trabajador (consulta)
abstract class MiCuadranteRepository {
  /// Turnos activos de [idPersonal] que empiezan a partir de [desde]
  Future<List<TurnoEntity>> getMisTurnos(String idPersonal, {required DateTime desde});

  /// Fichajes (entradas y salidas) de [idPersonal] entre [desde] y [hasta]
  Future<List<RegistroHorarioEntity>> getMisFichajes(
    String idPersonal, {
    required DateTime desde,
    required DateTime hasta,
  });

  /// Inicios de turno de [idPersonal] creados entre [desde] y [hasta]
  /// (traen la hora de salida declarada si se olvidó fichar)
  Future<List<InicioTurnoEntity>> getMisIniciosTurno(
    String idPersonal, {
    required DateTime desde,
    required DateTime hasta,
  });

  /// Ausencias activas de [idPersonal] (bajas, asuntos propios, permisos...)
  Future<List<AusenciaEntity>> getMisAusencias(String idPersonal);

  /// Vacaciones activas de [idPersonal]
  Future<List<VacacionesEntity>> getMisVacaciones(String idPersonal);

  /// Catálogo de tipos de ausencia (para mostrar el motivo)
  Future<List<TipoAusenciaEntity>> getTiposAusencia();

  /// Festivos y excepciones activos del calendario de la empresa
  Future<List<ExcepcionFestivoEntity>> getFestivos();

  /// Empresa del trabajador (cabecera del registro de jornada en PDF)
  Future<EmpresaTenantEntity?> getEmpresa(String empresaId);
}
