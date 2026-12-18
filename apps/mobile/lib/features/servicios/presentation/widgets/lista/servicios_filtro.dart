import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Filtros de la lista "Mis servicios"
class ServiciosFiltro {
  const ServiciosFiltro._();

  static bool _esHoy(TrasladoEntity t, DateTime hoy) {
    final DateTime? f = t.fecha;
    return f != null && f.year == hoy.year && f.month == hoy.month && f.day == hoy.day;
  }

  /// `true` si el traslado está programado para hoy
  static bool esDeHoy(TrasladoEntity t, {DateTime? ahora}) => _esHoy(t, ahora ?? DateTime.now());

  static bool _enCurso(TrasladoEntity t) => EstadoTraslado.fromValue(t.estado)?.estaEnCurso ?? false;

  /// Estados en los que la ambulancia ya está realizando el servicio
  static const Set<String> _enMarcha = <String>{'en_origen', 'saliendo_origen', 'en_transito', 'en_destino'};

  /// `true` si la ambulancia ya está realizando el servicio
  static bool enMarcha(TrasladoEntity t) => _enMarcha.contains(t.estado);

  /// `true` si el servicio espera que el conductor confirme la recepción
  static bool porConfirmarRecepcion(TrasladoEntity t) =>
      const <String>{'pendiente', 'asignado', 'enviado'}.contains(t.estado);

  /// Próximos servicios para la pantalla de inicio
  ///
  /// Solo los de HOY y, de otros días, los que ya están en marcha (un servicio
  /// que cruza la medianoche). Los pendientes de días pasados NO aparecen: el
  /// conductor los confundía con los de hoy (mismo paciente y hora parecida).
  /// Orden: primero el que está en marcha; después por fecha y hora.
  static List<TrasladoEntity> proximosParaInicio(List<TrasladoEntity> traslados, {DateTime? ahora}) {
    final DateTime hoy = ahora ?? DateTime.now();
    final List<TrasladoEntity> lista = traslados
        .where((TrasladoEntity t) => _enCurso(t) && (_esHoy(t, hoy) || _enMarcha.contains(t.estado)))
        .toList()
      ..sort((TrasladoEntity a, TrasladoEntity b) {
        final bool aMarcha = _enMarcha.contains(a.estado);
        final bool bMarcha = _enMarcha.contains(b.estado);
        if (aMarcha != bMarcha) return aMarcha ? -1 : 1;
        return _momento(a).compareTo(_momento(b));
      });
    return lista;
  }

  /// Fecha + hora (sin hora: al final del día). En ruta compartida manda la
  /// recogida estimada, así sus servicios salen en el orden de recogida.
  static DateTime _momento(TrasladoEntity t) {
    final DateTime f = t.fecha ?? DateTime(2100);
    final DateTime? h = (t.enRutaCompartida ? t.rutaHoraEstimada : null) ?? t.horaProgramada;
    return h == null ? DateTime(f.year, f.month, f.day, 23, 59) : DateTime(f.year, f.month, f.day, h.hour, h.minute);
  }

  /// Traslados de hoy que siguen activos, ordenados por hora programada
  static List<TrasladoEntity> activosDeHoy(List<TrasladoEntity> traslados, {DateTime? ahora}) {
    final DateTime hoy = ahora ?? DateTime.now();
    final List<TrasladoEntity> lista = traslados.where((TrasladoEntity t) => _esHoy(t, hoy) && _enCurso(t)).toList()
      ..sort((TrasladoEntity a, TrasladoEntity b) {
        if (a.horaProgramada == null && b.horaProgramada == null) return 0;
        if (a.horaProgramada == null) return 1;
        if (b.horaProgramada == null) return -1;
        return a.horaProgramada!.compareTo(b.horaProgramada!);
      });
    return lista;
  }

  /// Estados cerrados que no se listan en el día (los retira coordinación)
  static const Set<String> _ocultosEnDia = <String>{'anulado', 'cancelado'};

  /// Servicios de [dia] para "Mis servicios", ordenados por hora
  ///
  /// [activos] llegan del stream en tiempo real; [cerrados] de la consulta por
  /// fecha (finalizados, no realizados…). Si un id está en ambos, gana el activo.
  static List<TrasladoEntity> delDia({
    required List<TrasladoEntity> activos,
    required List<TrasladoEntity> cerrados,
    required DateTime dia,
  }) {
    final Set<String> ids = <String>{};
    final List<TrasladoEntity> lista = <TrasladoEntity>[
      for (final TrasladoEntity t in activos)
        if (_esHoy(t, dia) && _enCurso(t) && ids.add(t.id)) t,
      for (final TrasladoEntity t in cerrados)
        if (_esHoy(t, dia) && !_enCurso(t) && !_ocultosEnDia.contains(t.estado) && ids.add(t.id)) t,
    ]..sort((TrasladoEntity a, TrasladoEntity b) => _momento(a).compareTo(_momento(b)));
    return lista;
  }

  /// `true` si el traslado sigue en curso (admite acciones)
  static bool estaEnCurso(TrasladoEntity t) => _enCurso(t);

  /// (activos, totales) de hoy, para la cabecera
  static (int, int) contadoresDeHoy(List<TrasladoEntity> traslados, {DateTime? ahora}) {
    final DateTime hoy = ahora ?? DateTime.now();
    final List<TrasladoEntity> deHoy = traslados.where((TrasladoEntity t) => _esHoy(t, hoy)).toList();
    return (deHoy.where(_enCurso).length, deHoy.length);
  }
}
