import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';

import '../../domain/repositories/jefatura_personal_repository.dart';

/// Pass-through a los datasources del core (jefatura de personal + saldos de ausencia)
class JefaturaPersonalRepositoryImpl implements JefaturaPersonalRepository {
  JefaturaPersonalRepositoryImpl()
      : _dataSource = JefaturaPersonalDataSourceFactory.createSupabase(),
        _cupos = CuposAusenciaDataSourceFactory.createSupabase();

  final JefaturaPersonalDataSource _dataSource;
  final CuposAusenciaDataSource _cupos;

  @override
  Future<ResumenJefePersonalEntity> getResumen() {
    debugPrint('📦 JefaturaPersonalRepository: resumen');
    return _dataSource.getResumen();
  }

  @override
  Future<List<SolicitudPersonalEntity>> getSolicitudes(EstadoSolicitudPersonal estado) {
    debugPrint('📦 JefaturaPersonalRepository: solicitudes ${estado.valor}');
    return _dataSource.getSolicitudes(estado);
  }

  @override
  Future<void> resolverSolicitud({
    required TipoSolicitudPersonal tipo,
    required String id,
    required bool aprobar,
    String? motivo,
  }) {
    return _dataSource.resolverSolicitud(tipo: tipo, id: id, aprobar: aprobar, motivo: motivo);
  }

  @override
  Future<List<PersonalEstadoEntity>> getPlantilla() => _dataSource.getPlantilla();

  @override
  Future<FichaPersonalJefaturaEntity> getFichaPersonal(String personalId) => _dataSource.getFichaPersonal(personalId);

  @override
  Future<List<SaldoAusenciaEntity>> getSaldos(String personalId) => _cupos.getSaldos(personalId: personalId);

  @override
  Future<List<CoberturaFranjaEntity>> getCuadrante(DateTime fecha) => _dataSource.getCuadrante(fecha);

  @override
  Future<List<FichajeJefaturaEntity>> getFichajes() => _dataSource.getFichajes();

  @override
  Future<void> resolverFichaje({
    required String inicioId,
    required AccionFichajeJefatura accion,
    String? motivo,
    DateTime? horaSalida,
  }) {
    return _dataSource.resolverFichaje(inicioId: inicioId, accion: accion, motivo: motivo, horaSalida: horaSalida);
  }
}
