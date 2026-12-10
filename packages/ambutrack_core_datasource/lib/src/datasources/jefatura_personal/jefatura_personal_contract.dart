import 'entities/correccion_fichaje_entity.dart';
import 'entities/cuadrante_jefatura_entity.dart';
import 'entities/fichaje_jefatura_entity.dart';
import 'entities/personal_estado_entity.dart';
import 'entities/resumen_jefe_personal_entity.dart';
import 'entities/solicitud_personal_entity.dart';

/// Datos y acciones del modo Jefe de Personal (app móvil).
///
/// Todo pasa por RPC `fn_jp_*`, que exigen rol admin/jefe_personal y limitan a la
/// empresa del usuario.
abstract class JefaturaPersonalDataSource {
  Future<ResumenJefePersonalEntity> getResumen();

  Future<List<SolicitudPersonalEntity>> getSolicitudes(EstadoSolicitudPersonal estado);

  /// Aprueba o rechaza (motivo obligatorio) una solicitud pendiente. Avisa al trabajador.
  Future<void> resolverSolicitud({
    required TipoSolicitudPersonal tipo,
    required String id,
    required bool aprobar,
    String? motivo,
  });

  Future<List<PersonalEstadoEntity>> getPlantilla();

  Future<FichaPersonalJefaturaEntity> getFichaPersonal(String personalId);

  Future<List<CoberturaFranjaEntity>> getCuadrante(DateTime fecha);

  Future<List<FichajeJefaturaEntity>> getFichajes();

  /// Valida/rechaza un inicio fuera de base o cierra una jornada abierta. Nunca los propios.
  Future<void> resolverFichaje({
    required String inicioId,
    required AccionFichajeJefatura accion,
    String? motivo,
    DateTime? horaSalida,
  });

  /// Corrige la entrada y la salida de una jornada (motivo obligatorio, queda auditado)
  Future<void> corregirFichaje({
    required String inicioId,
    required DateTime entrada,
    required DateTime salida,
    required String motivo,
  });

  /// Correcciones de los últimos 7 días
  Future<List<CorreccionFichajeEntity>> getCorreccionesFichaje();

  /// Cobertura por franja de los 7 días desde [desde]
  Future<List<CoberturaDiaEntity>> getCuadranteSemana(DateTime desde);

  /// Personal disponible para un hueco, ordenado por idoneidad
  Future<List<CandidatoHuecoEntity>> getCandidatosHueco({
    required DateTime fecha,
    required FranjaTurno franja,
    String? dotacionId,
  });

  /// Crea el turno del trabajador para cubrir el hueco y le avisa
  Future<void> asignarHueco({
    required DateTime fecha,
    required FranjaTurno franja,
    required String personalId,
    String? dotacionId,
  });

  /// Solicitudes pendientes de la empresa
  Future<int> contarPendientes();

  /// URL temporal para abrir un justificante (ruta de Storage o URL guardada). null si no es accesible.
  Future<String?> urlJustificante(String ref);
}
