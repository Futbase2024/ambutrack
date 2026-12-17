import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

/// Punto guardado del domicilio de los pacientes (ficha del paciente → minimapa).
///
/// Los mapas lo usan antes que el buscador de direcciones: es el punto que
/// coordinación ha revisado, y no depende de que Nominatim encuentre la calle.
class DomiciliosGuardados {
  DomiciliosGuardados({UbicacionesDireccionDataSource? datasource}) : _ds = datasource;

  UbicacionesDireccionDataSource? _ds;
  UbicacionesDireccionDataSource get _fuente => _ds ??= UbicacionesDireccionDataSourceFactory.createSupabase();

  static const String _domicilio = 'domicilio_paciente';

  final Map<String, LatLng> _puntos = <String, LatLng>{};
  final Set<String> _consultados = <String>{};

  /// Punto guardado de ese extremo si es el domicilio del paciente
  LatLng? de(TrasladoEntity t, {required bool origen}) {
    final String? id = t.idPaciente;
    if (id == null || (origen ? t.tipoOrigen : t.tipoDestino) != _domicilio) {
      return null;
    }
    return _puntos[id];
  }

  /// Lee los pacientes aún no consultados. true = hay puntos nuevos
  Future<bool> cargar(Iterable<TrasladoEntity> traslados) async {
    final List<String> ids = <String>{
      for (final TrasladoEntity t in traslados)
        if (t.idPaciente != null && (t.tipoOrigen == _domicilio || t.tipoDestino == _domicilio)) t.idPaciente!,
    }.where((String id) => !_consultados.contains(id)).toList();
    if (ids.isEmpty) {
      return false;
    }
    try {
      final Map<String, UbicacionDireccionEntity> leidos = await _fuente.getPacientes(ids);
      _consultados.addAll(ids);
      leidos.forEach((String id, UbicacionDireccionEntity u) => _puntos[id] = LatLng(u.latitud, u.longitud));
      return leidos.isNotEmpty;
    } catch (e) {
      debugPrint('📍 Domicilios guardados: no se pudieron leer: $e');
      return false;
    }
  }
}
