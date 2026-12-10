import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Datos y acciones del modo Jefe de Personal
abstract class JefaturaPersonalRepository {
  Future<ResumenJefePersonalEntity> getResumen();

  Future<List<SolicitudPersonalEntity>> getSolicitudes(EstadoSolicitudPersonal estado);

  Future<void> resolverSolicitud({
    required TipoSolicitudPersonal tipo,
    required String id,
    required bool aprobar,
    String? motivo,
  });

  Future<List<PersonalEstadoEntity>> getPlantilla();

  Future<FichaPersonalJefaturaEntity> getFichaPersonal(String personalId);

  /// Saldos de días del año en curso de un trabajador
  Future<List<SaldoAusenciaEntity>> getSaldos(String personalId);

  Future<List<CoberturaFranjaEntity>> getCuadrante(DateTime fecha);

  Future<List<FichajeJefaturaEntity>> getFichajes();

  Future<void> resolverFichaje({
    required String inicioId,
    required AccionFichajeJefatura accion,
    String? motivo,
    DateTime? horaSalida,
  });

  Future<void> corregirFichaje({
    required String inicioId,
    required DateTime entrada,
    required DateTime salida,
    required String motivo,
  });

  Future<List<CorreccionFichajeEntity>> getCorreccionesFichaje();

  Future<List<CoberturaDiaEntity>> getCuadranteSemana(DateTime desde);

  Future<List<CandidatoHuecoEntity>> getCandidatosHueco({
    required DateTime fecha,
    required FranjaTurno franja,
    String? dotacionId,
  });

  Future<void> asignarHueco({
    required DateTime fecha,
    required FranjaTurno franja,
    required String personalId,
    String? dotacionId,
  });

  Future<int> contarPendientes();

  Future<String?> urlJustificante(String ref);
}
