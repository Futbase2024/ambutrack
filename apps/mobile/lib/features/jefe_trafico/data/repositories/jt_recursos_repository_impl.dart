import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';

import '../../domain/repositories/jt_recursos_repository.dart';

/// Pass-through a los datasources de vehículos, GPS, personal y turnos del core
class JtRecursosRepositoryImpl implements JtRecursosRepository {
  JtRecursosRepositoryImpl()
    : _vehiculos = VehiculoDataSourceFactory.createSupabase(),
      _ubicaciones = UbicacionesVehiculoDataSourceFactory.createSupabase(),
      _personal = TPersonalDataSourceFactory.createSupabase(),
      _tecnicos = TecnicosEnTurnoDataSourceFactory.createSupabase();

  final VehiculoDataSource _vehiculos;
  final UbicacionesVehiculoDataSource _ubicaciones;
  final TPersonalDataSource _personal;
  final TecnicosEnTurnoDataSource _tecnicos;

  @override
  Future<List<VehiculoEntity>> getVehiculos() {
    debugPrint('📦 [JtRecursosRepository] Cargando vehículos');
    return _vehiculos.getAll();
  }

  @override
  Future<List<UbicacionVehiculoEntity>> getUltimasUbicaciones() => _ubicaciones.getUltimas();

  @override
  Future<List<TPersonalEntity>> getPersonalActivo() => _personal.getActivos();

  @override
  Future<TPersonalEntity?> getPersonal(String id) => _personal.getById(id);

  @override
  Future<List<TecnicoEnTurnoEntity>> getTecnicosEnTurno(DateTime ahora) => _tecnicos.getTecnicosEnTurno(ahora: ahora);
}
