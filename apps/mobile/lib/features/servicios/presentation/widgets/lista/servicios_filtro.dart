import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Filtros de la lista "Mis servicios"
class ServiciosFiltro {
  const ServiciosFiltro._();

  static bool _esHoy(TrasladoEntity t, DateTime hoy) {
    final DateTime? f = t.fecha;
    return f != null && f.year == hoy.year && f.month == hoy.month && f.day == hoy.day;
  }

  static bool _enCurso(TrasladoEntity t) => EstadoTraslado.fromValue(t.estado)?.estaEnCurso ?? false;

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

  /// (activos, totales) de hoy, para la cabecera
  static (int, int) contadoresDeHoy(List<TrasladoEntity> traslados, {DateTime? ahora}) {
    final DateTime hoy = ahora ?? DateTime.now();
    final List<TrasladoEntity> deHoy = traslados.where((TrasladoEntity t) => _esHoy(t, hoy)).toList();
    return (deHoy.where(_enCurso).length, deHoy.length);
  }
}
