import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Una parada de la ruta compartida: recoger o dejar al paciente de [traslado]
class ParadaRutaConductor {
  const ParadaRutaConductor({required this.traslado, required this.esRecogida, required this.orden});

  final TrasladoEntity traslado;
  final bool esRecogida;

  /// Posición 1…n en la ruta aceptada por coordinación
  final int orden;

  /// Hora orientativa: recogida estimada al recoger; cita (si hay) al dejar
  DateTime? get hora => esRecogida ? traslado.rutaHoraEstimada : traslado.horaCita;
}

/// Ruta compartida del conductor (varios pacientes a la vez): las paradas en el
/// orden que aceptó coordinación y cuál toca ahora.
///
/// Cada traslado con ruta aporta dos paradas: recoger en `rutaOrdenRecogida` y
/// dejar en `rutaOrdenEntrega`. Solo cuentan los traslados aún en curso.
class RutaCompartidaConductor {
  const RutaCompartidaConductor._(this.paradas);

  /// Construye la ruta con los traslados de [traslados] que tienen orden de ruta
  factory RutaCompartidaConductor.de(Iterable<TrasladoEntity> traslados) {
    final List<ParadaRutaConductor> paradas = <ParadaRutaConductor>[
      for (final TrasladoEntity t in traslados)
        if (t.enRutaCompartida && !terminado(t)) ...<ParadaRutaConductor>[
          ParadaRutaConductor(traslado: t, esRecogida: true, orden: t.rutaOrdenRecogida!),
          ParadaRutaConductor(traslado: t, esRecogida: false, orden: t.rutaOrdenEntrega!),
        ],
    ]..sort((ParadaRutaConductor a, ParadaRutaConductor b) => a.orden.compareTo(b.orden));
    return RutaCompartidaConductor._(paradas);
  }

  /// Paradas ordenadas (las de traslados ya terminados no aparecen)
  final List<ParadaRutaConductor> paradas;

  bool get vacia => paradas.isEmpty;

  /// Con el paciente a bordo (ya ha salido del origen)
  static const Set<String> _aBordo = <String>{'saliendo_origen', 'en_transito', 'en_destino'};

  /// Finalizado, cancelado, anulado, suspendido o no realizado
  static bool terminado(TrasladoEntity t) => !(EstadoTraslado.fromValue(t.estado)?.estaEnCurso ?? true);

  /// El paciente ya va en la ambulancia
  static bool recogido(TrasladoEntity t) => _aBordo.contains(t.estado);

  /// ¿Falta hacer esta parada? (al llegar al origen la recogida sigue pendiente hasta salir)
  static bool pendiente(ParadaRutaConductor p) => p.esRecogida ? !recogido(p.traslado) : !terminado(p.traslado);

  /// Primera parada que falta por hacer (null = ruta terminada o sin ruta)
  ParadaRutaConductor? get siguiente {
    for (final ParadaRutaConductor p in paradas) {
      if (pendiente(p)) return p;
    }
    return null;
  }

  /// Posición 1…n de [p] entre las paradas que quedan en la ruta
  int numeroDe(ParadaRutaConductor p) => paradas.indexOf(p) + 1;

  /// Traslados en ruta, ordenados por su parada de recogida
  List<TrasladoEntity> get traslados => <TrasladoEntity>[
    for (final ParadaRutaConductor p in paradas)
      if (p.esRecogida) p.traslado,
  ];
}
