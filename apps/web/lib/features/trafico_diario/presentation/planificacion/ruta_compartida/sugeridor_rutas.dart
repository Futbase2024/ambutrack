import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/calculo_ruta_compartida.dart';
import 'package:latlong2/latlong.dart';

/// Posición de un extremo del traslado en el mapa (null = sin ubicar)
typedef PuntoTraslado = LatLng? Function(TrasladoEntity t, {required bool origen});

/// Qué comparten los traslados de una sugerencia
enum ComunRuta {
  /// Van al mismo sitio (idas al hospital)
  destino,

  /// Salen del mismo sitio (vueltas desde el hospital)
  origen,
}

/// Grupo de 2 a 4 traslados que podrían ir juntos en un vehículo
class SugerenciaRuta {
  const SugerenciaRuta({required this.traslados, required this.comun});

  /// Ordenados por hora
  final List<TrasladoEntity> traslados;
  final ComunRuta comun;

  List<String> get ids => <String>[for (final TrasladoEntity t in traslados) t.id];
}

/// Propone agrupaciones de traslados sin asignar que encajan juntos.
///
/// Es una primera criba rápida (en línea recta, sin pedir tiempos por carretera):
/// mismo destino (o mismo origen) a menos de [radioComunKm], horas a menos de
/// [ventanaMin] de la del primero y sin dar un rodeo de más de [factorRodeo].
///
/// El rodeo compara el recorrido juntos (del domicilio más lejano al más cercano
/// y luego el destino) con el trayecto directo más largo. Si los domicilios quedan
/// a ambos lados del destino el rodeo se dispara y conviene mandar dos vehículos.
/// El orden y las horas de verdad los calcula después la ruta compartida.
class SugeridorRutas {
  const SugeridorRutas({
    this.maxTraslados = 4,
    this.ventanaMin = 45,
    this.radioComunKm = 2,
    this.factorRodeo = 1.4,
  });

  final int maxTraslados;
  final int ventanaMin;
  final double radioComunKm;

  /// Recorrido juntos / trayecto directo más largo (1.4 = hasta un 40 % más)
  final double factorRodeo;

  static const Distance _distancia = Distance();

  List<SugerenciaRuta> sugerir(List<TrasladoEntity> traslados, PuntoTraslado punto) {
    final List<TrasladoEntity> candidatos = traslados
        .where((TrasladoEntity t) => t.idConductor == null && CalculoRutaCompartida.sinEmpezar(t))
        .where((TrasladoEntity t) => _minuto(t) != null && punto(t, origen: true) != null && punto(t, origen: false) != null)
        .toList()
      ..sort((TrasladoEntity a, TrasladoEntity b) => _minuto(a)!.compareTo(_minuto(b)!));
    final Set<String> usados = <String>{};
    final List<SugerenciaRuta> res = <SugerenciaRuta>[];
    for (final TrasladoEntity semilla in candidatos) {
      if (usados.contains(semilla.id)) {
        continue;
      }
      for (final ComunRuta comun in ComunRuta.values) {
        final List<TrasladoEntity> grupo = _grupo(semilla, comun, candidatos, usados, punto);
        if (grupo.length >= 2) {
          usados.addAll(grupo.map((TrasladoEntity t) => t.id));
          res.add(SugerenciaRuta(traslados: grupo, comun: comun));
          break;
        }
      }
    }
    return res;
  }

  List<TrasladoEntity> _grupo(
    TrasladoEntity semilla,
    ComunRuta comun,
    List<TrasladoEntity> candidatos,
    Set<String> usados,
    PuntoTraslado punto,
  ) {
    final bool porDestino = comun == ComunRuta.destino;
    final LatLng lugarComun = punto(semilla, origen: !porDestino)!;
    final List<TrasladoEntity> grupo = <TrasladoEntity>[semilla];
    for (final TrasladoEntity t in candidatos) {
      if (grupo.length >= maxTraslados) {
        break;
      }
      if (t.id == semilla.id || usados.contains(t.id)) {
        continue;
      }
      final bool horaCerca = (_minuto(t)! - _minuto(semilla)!).abs() <= ventanaMin;
      final bool comparte = _km(punto(t, origen: !porDestino)!, lugarComun) <= radioComunKm;
      if (!horaCerca || !comparte) {
        continue;
      }
      // Los domicilios no pueden obligar a dar un rodeo (p. ej. a ambos lados del destino)
      final List<LatLng> domicilios = <LatLng>[
        for (final TrasladoEntity g in <TrasladoEntity>[...grupo, t]) punto(g, origen: porDestino)!,
      ];
      if (rodeoAceptable(domicilios, lugarComun)) {
        grupo.add(t);
      }
    }
    return grupo;
  }

  /// Si recoger (o dejar) todos los [domicilios] en un viaje no se alarga más de
  /// [factorRodeo] respecto al trayecto directo más largo hasta [comun]
  bool rodeoAceptable(List<LatLng> domicilios, LatLng comun) {
    final double directo = kmDirecto(domicilios, comun);
    // Domicilios casi en el mismo punto que el destino: no hay rodeo que medir
    return directo < 1 || kmJuntos(domicilios, comun) <= directo * factorRodeo;
  }

  /// Km en línea recta pasando por todos, del más lejano al más cercano, hasta [comun]
  double kmJuntos(List<LatLng> domicilios, LatLng comun) {
    final List<LatLng> orden = <LatLng>[...domicilios]
      ..sort((LatLng a, LatLng b) => _km(b, comun).compareTo(_km(a, comun)));
    double total = 0;
    for (int i = 0; i < orden.length - 1; i++) {
      total += _km(orden[i], orden[i + 1]);
    }
    return total + _km(orden.last, comun);
  }

  /// Km en línea recta del domicilio más lejano a [comun]
  double kmDirecto(List<LatLng> domicilios, LatLng comun) =>
      domicilios.map((LatLng d) => _km(d, comun)).reduce((double a, double b) => a > b ? a : b);

  /// Si dos puntos están a menos de [radioComunKm] (cuentan como el mismo sitio)
  bool mismoSitio(LatLng a, LatLng b) => _km(a, b) <= radioComunKm;

  static double _km(LatLng a, LatLng b) => _distancia.as(LengthUnit.Kilometer, a, b);

  /// Minuto del día de la hora que manda: la cita si la hay; si no, la programada
  static int? _minuto(TrasladoEntity t) {
    final DateTime? h = (t.horaCita ?? t.horaProgramada)?.toLocal();
    return h == null ? null : h.hour * 60 + h.minute;
  }
}
