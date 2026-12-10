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
}
