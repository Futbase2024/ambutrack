import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/services/osrm_trazado_service.dart';
import '../../domain/repositories/ruta_mapa_repository.dart';
import '../../domain/repositories/traslado_catalogos_repository.dart';

/// Pass-through: puntos de pacientes (core), centros (catálogo en caché) y trazado OSRM
class RutaMapaRepositoryImpl implements RutaMapaRepository {
  RutaMapaRepositoryImpl({required TrasladoCatalogosRepository catalogos, OsrmTrazadoService? osrm})
      : _catalogos = catalogos,
        _osrm = osrm ?? OsrmTrazadoService(),
        _ubicaciones = UbicacionesDireccionDataSourceFactory.createSupabase();

  final TrasladoCatalogosRepository _catalogos;
  final OsrmTrazadoService _osrm;
  final UbicacionesDireccionDataSource _ubicaciones;

  @override
  Future<Map<String, UbicacionDireccionEntity>> getPuntosPacientes(List<String> pacienteIds) async {
    debugPrint('📦 [RutaMapa] Puntos de ${pacienteIds.length} pacientes');
    return await _ubicaciones.getPacientes(pacienteIds);
  }

  @override
  Future<List<CentroHospitalarioEntity>> getCentros() async => await _catalogos.getCentrosHospitalarios();

  @override
  Future<List<LatLng>?> getTrazado(List<LatLng> puntos) async => await _osrm.trazado(puntos);
}
