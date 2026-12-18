import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/sugeridor_rutas.dart';
import 'package:latlong2/latlong.dart';

/// Rodeo excesivo en una ruta elegida a mano (domicilios a ambos lados del destino, p. ej.)
class AvisoRodeo {
  const AvisoRodeo({required this.kmJuntos, required this.kmDirecto, required this.comun, this.sobra});

  /// Recorrido en línea recta pasando por todos
  final double kmJuntos;

  /// Trayecto directo más largo hasta (o desde) el sitio común
  final double kmDirecto;
  final ComunRuta comun;

  /// El traslado que, quitándolo, deja la ruta sin rodeo (null = no hay uno solo)
  final TrasladoEntity? sobra;

  double get kmDeMas => kmJuntos - kmDirecto;
}

/// Revisa si los traslados elegidos a mano obligan a dar un rodeo.
///
/// Solo se puede juzgar si comparten destino (idas) u origen (vueltas) y están ubicados;
/// en otro caso no avisa.
class RevisionRodeo {
  const RevisionRodeo([this.sugeridor = const SugeridorRutas()]);

  final SugeridorRutas sugeridor;

  AvisoRodeo? revisar(List<TrasladoEntity> elegidos, PuntoTraslado punto) {
    final List<TrasladoEntity> ubicados = elegidos
        .where((TrasladoEntity t) => punto(t, origen: true) != null && punto(t, origen: false) != null)
        .toList();
    if (ubicados.length < 2) {
      return null;
    }
    final ComunRuta? comun = _comun(ubicados, punto);
    if (comun == null) {
      return null;
    }
    final bool porDestino = comun == ComunRuta.destino;
    final LatLng lugar = punto(ubicados.first, origen: !porDestino)!;
    List<LatLng> domicilios(Iterable<TrasladoEntity> ts) =>
        <LatLng>[for (final TrasladoEntity t in ts) punto(t, origen: porDestino)!];
    final List<LatLng> todos = domicilios(ubicados);
    if (sugeridor.rodeoAceptable(todos, lugar)) {
      return null;
    }
    return AvisoRodeo(
      kmJuntos: sugeridor.kmJuntos(todos, lugar),
      kmDirecto: sugeridor.kmDirecto(todos, lugar),
      comun: comun,
      sobra: _sobra(ubicados, lugar, domicilios),
    );
  }

  /// Si todos van al mismo sitio (o salen del mismo)
  ComunRuta? _comun(List<TrasladoEntity> ts, PuntoTraslado punto) {
    for (final ComunRuta c in ComunRuta.values) {
      final bool origen = c == ComunRuta.origen;
      final LatLng ref = punto(ts.first, origen: origen)!;
      if (ts.every((TrasladoEntity t) => sugeridor.mismoSitio(punto(t, origen: origen)!, ref))) {
        return c;
      }
    }
    return null;
  }

  /// El traslado cuya salida deja la ruta más corta sin rodeo
  TrasladoEntity? _sobra(
    List<TrasladoEntity> ts,
    LatLng lugar,
    List<LatLng> Function(Iterable<TrasladoEntity> ts) domicilios,
  ) {
    TrasladoEntity? mejor;
    double mejorKm = double.infinity;
    for (final TrasladoEntity quitar in ts) {
      final List<LatLng> resto = domicilios(ts.where((TrasladoEntity t) => t.id != quitar.id));
      final double km = sugeridor.kmJuntos(resto, lugar);
      if (sugeridor.rodeoAceptable(resto, lugar) && km < mejorKm) {
        mejor = quitar;
        mejorKm = km;
      }
    }
    return mejor;
  }
}
