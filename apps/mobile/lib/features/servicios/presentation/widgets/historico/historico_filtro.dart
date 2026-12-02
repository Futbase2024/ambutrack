import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Filtro y orden del histórico de servicios
class HistoricoFiltro {
  const HistoricoFiltro._();

  /// Estados seleccionables (sin el alias `recibido`, que duplicaba el chip)
  static final List<EstadoTraslado> estados =
      EstadoTraslado.values.where((EstadoTraslado e) => e != EstadoTraslado.recibido).toList();

  static DateTime _dia(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Rango [desde, hasta] (días completos), estado opcional; más reciente primero
  static List<TrasladoEntity> aplicar(
    List<TrasladoEntity> traslados, {
    required DateTime desde,
    required DateTime hasta,
    EstadoTraslado? estado,
  }) {
    final DateTime inicio = _dia(desde);
    final DateTime fin = _dia(hasta);
    final List<TrasladoEntity> lista = traslados.where((TrasladoEntity t) {
      final DateTime? f = t.fecha;
      if (f == null) return false;
      final DateTime dia = _dia(f);
      if (dia.isBefore(inicio) || dia.isAfter(fin)) return false;
      return estado == null || EstadoTraslado.fromValue(t.estado) == estado;
    }).toList();

    lista.sort((TrasladoEntity a, TrasladoEntity b) {
      final int porFecha = _comparar(b.fecha, a.fecha);
      return porFecha != 0 ? porFecha : _comparar(b.horaProgramada, a.horaProgramada);
    });
    return lista;
  }

  /// Compara con los null al final
  static int _comparar(DateTime? a, DateTime? b) {
    if (a == null && b == null) return 0;
    if (a == null) return 1;
    if (b == null) return -1;
    return a.compareTo(b);
  }
}
