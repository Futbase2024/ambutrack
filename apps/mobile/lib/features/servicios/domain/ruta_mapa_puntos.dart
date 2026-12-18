import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:latlong2/latlong.dart';

import 'ruta_compartida_conductor.dart';

/// Coordenadas de cada parada de la ruta compartida, con los puntos que ya
/// guarda la web: domicilio del paciente y `coordenadas_gps` del centro.
/// "Otro domicilio" no tiene punto guardado: esa parada sale en la lista pero no en el mapa.
class RutaMapaPuntos {
  const RutaMapaPuntos._();

  static const String _domicilio = 'domicilio_paciente';
  static const String _centro = 'centro_hospitalario';

  /// Clave única de una parada (un traslado aporta recogida y entrega)
  static String clave(ParadaRutaConductor p) => '${p.traslado.id}|${p.esRecogida ? 'R' : 'D'}';

  /// Punto de cada parada que se ha podido ubicar
  static Map<String, LatLng> resolver({
    required List<ParadaRutaConductor> paradas,
    required Map<String, UbicacionDireccionEntity> pacientes,
    required List<CentroHospitalarioEntity> centros,
  }) {
    return <String, LatLng>{
      for (final ParadaRutaConductor p in paradas)
        if (punto(p, pacientes: pacientes, centros: centros) case final LatLng ll) clave(p): ll,
    };
  }

  static LatLng? punto(
    ParadaRutaConductor p, {
    required Map<String, UbicacionDireccionEntity> pacientes,
    required List<CentroHospitalarioEntity> centros,
  }) {
    final TrasladoEntity t = p.traslado;
    final String? tipo = p.esRecogida ? t.tipoOrigen : t.tipoDestino;
    if (tipo == _domicilio) return _paciente(t, pacientes);
    if (tipo == _centro) return leerPunto(_buscarCentro(centros, p.esRecogida ? t.origen : t.destino)?.coordenadasGps);
    return null;
  }

  static LatLng? _paciente(TrasladoEntity t, Map<String, UbicacionDireccionEntity> pacientes) {
    final UbicacionDireccionEntity? u = pacientes[t.idPaciente];
    if (u != null) return LatLng(u.latitud, u.longitud);
    final PacienteEntity? p = t.paciente;
    final double? lat = p?.recogidaLatitud ?? p?.domicilioLatitud;
    final double? lng = p?.recogidaLongitud ?? p?.domicilioLongitud;
    return (lat != null && lng != null) ? LatLng(lat, lng) : null;
  }

  /// El traslado guarda el NOMBRE del centro (o, en datos antiguos, su ID)
  static CentroHospitalarioEntity? _buscarCentro(List<CentroHospitalarioEntity> centros, String? valor) {
    if (valor == null || valor.trim().isEmpty) return null;
    final String buscado = valor.trim().toUpperCase();
    for (final CentroHospitalarioEntity c in centros) {
      if (c.id == valor || c.nombre.trim().toUpperCase() == buscado) return c;
    }
    return null;
  }

  /// `point` de Postgres "(lng,lat)" → [LatLng]; null si no es un par de números
  static LatLng? leerPunto(String? texto) {
    if (texto == null) return null;
    final List<String> partes = texto.replaceAll(RegExp(r'[()\s]'), '').split(',');
    if (partes.length != 2) return null;
    final double? lng = double.tryParse(partes[0]);
    final double? lat = double.tryParse(partes[1]);
    return (lat == null || lng == null) ? null : LatLng(lat, lng);
  }
}
