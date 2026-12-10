import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';

import '../../domain/repositories/jm_planificacion_repository.dart';

/// Pass-through a los datasources de jefatura de mantenimiento y talleres del core
class JmPlanificacionRepositoryImpl implements JmPlanificacionRepository {
  JmPlanificacionRepositoryImpl()
    : _jefatura = JefaturaMantenimientoDataSourceFactory.createSupabase(),
      _talleres = TalleresDataSourceFactory.createSupabase();

  final JefaturaMantenimientoDataSource _jefatura;
  final TalleresDataSource _talleres;

  @override
  Future<List<CitaMantenimientoEntity>> getAgenda({required DateTime desde, required DateTime hasta}) {
    debugPrint('📦 [JmPlanificacionRepository] Agenda $desde → $hasta');
    return _jefatura.getAgenda(desde: desde, hasta: hasta);
  }

  @override
  Future<String> programarCita({
    required String vehiculoId,
    required TipoCitaMantenimiento tipo,
    required DateTime inicio,
    required DateTime fin,
    String? tallerId,
    bool avisarTrafico = true,
  }) {
    return _jefatura.programarCita(
      vehiculoId: vehiculoId,
      tipo: tipo,
      inicio: inicio,
      fin: fin,
      tallerId: tallerId,
      avisarTrafico: avisarTrafico,
    );
  }

  @override
  Future<List<TallerEntity>> getTalleres() => _talleres.getActivos();
}
