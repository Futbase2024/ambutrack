import 'package:flutter/foundation.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import '../../domain/repositories/traslado_catalogos_repository.dart';

/// Pass-through a los datasources del core.
///
/// Los centros se guardan en memoria tras la primera carga: el detalle se abre
/// muchas veces por turno y el catálogo apenas cambia.
class TrasladoCatalogosRepositoryImpl implements TrasladoCatalogosRepository {
  TrasladoCatalogosRepositoryImpl()
      : _centros = CentroHospitalarioDataSourceFactory.createSupabase(),
        _tiposVehiculo = TipoVehiculoDataSourceFactory.createSupabase();

  final CentroHospitalarioDataSource _centros;
  final TipoVehiculoDataSource _tiposVehiculo;

  List<CentroHospitalarioEntity>? _cacheCentros;
  final Map<String, TipoVehiculoEntity?> _cacheTipos = <String, TipoVehiculoEntity?>{};

  @override
  Future<List<CentroHospitalarioEntity>> getCentrosHospitalarios() async {
    final List<CentroHospitalarioEntity>? cache = _cacheCentros;
    if (cache != null) return cache;
    debugPrint('📦 [TrasladoCatalogos] Cargando centros hospitalarios...');
    return _cacheCentros = await _centros.getAll();
  }

  @override
  Future<TipoVehiculoEntity?> getTipoVehiculo(String id) async {
    if (_cacheTipos.containsKey(id)) return _cacheTipos[id];
    return _cacheTipos[id] = await _tiposVehiculo.getById(id);
  }
}
