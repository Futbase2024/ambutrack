import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/taller/domain/repositories/cita_mantenimiento_repository.dart';
import 'package:flutter/foundation.dart';

/// Repositorio pass-through de citas de taller/ITV (registro manual en el locator)
class CitaMantenimientoRepositoryImpl implements CitaMantenimientoRepository {
  CitaMantenimientoRepositoryImpl() : _dataSource = JefaturaMantenimientoDataSourceFactory.createSupabase();

  final JefaturaMantenimientoDataSource _dataSource;

  @override
  Future<String> programarCita({
    required String vehiculoId,
    required TipoCitaMantenimiento tipo,
    required DateTime inicio,
    required DateTime fin,
    String? tallerId,
    String? descripcion,
    bool avisarTrafico = true,
  }) {
    debugPrint('📦 CitaMantenimientoRepository: programar ${tipo.valor} para $vehiculoId');
    return _dataSource.programarCita(
      vehiculoId: vehiculoId,
      tipo: tipo,
      inicio: inicio,
      fin: fin,
      tallerId: tallerId,
      descripcion: descripcion,
      avisarTrafico: avisarTrafico,
    );
  }
}
