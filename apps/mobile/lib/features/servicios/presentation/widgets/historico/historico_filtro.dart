import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Servicios de un mismo día en el histórico
class HistoricoGrupoDia {
  const HistoricoGrupoDia({required this.dia, required this.traslados});

  final DateTime dia;
  final List<TrasladoEntity> traslados;
}

/// Filtro, orden, agrupación y textos de fechas del histórico de servicios
class HistoricoFiltro {
  const HistoricoFiltro._();

  static const List<String> _meses = <String>[
    'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', //
    'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
  ];
  static const List<String> _diasSemana = <String>['Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo'];

  static DateTime dia(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Rango [desde, hasta] (días completos), búsqueda por paciente y, si se
  /// pasa [conIncidencia], solo esos traslados. Más reciente primero.
  static List<TrasladoEntity> aplicar(
    List<TrasladoEntity> traslados, {
    required DateTime desde,
    required DateTime hasta,
    String busqueda = '',
    Set<String>? conIncidencia,
  }) {
    final DateTime inicio = dia(desde);
    final DateTime fin = dia(hasta);
    final String q = normalizar(busqueda);
    final List<TrasladoEntity> lista = traslados.where((TrasladoEntity t) {
      final DateTime? f = t.fecha;
      if (f == null) return false;
      final DateTime d = dia(f);
      if (d.isBefore(inicio) || d.isAfter(fin)) return false;
      if (conIncidencia != null && !conIncidencia.contains(t.id)) return false;
      return q.isEmpty || normalizar(t.pacienteNombre ?? '').contains(q);
    }).toList();

    lista.sort((TrasladoEntity a, TrasladoEntity b) {
      final int porFecha = _comparar(b.fecha, a.fecha);
      return porFecha != 0 ? porFecha : _comparar(a.horaProgramada, b.horaProgramada);
    });
    return lista;
  }

  /// Agrupa por día manteniendo el orden recibido (días recientes primero,
  /// dentro del día por hora ascendente)
  static List<HistoricoGrupoDia> agruparPorDia(List<TrasladoEntity> ordenados) {
    final List<HistoricoGrupoDia> grupos = <HistoricoGrupoDia>[];
    for (final TrasladoEntity t in ordenados) {
      final DateTime d = dia(t.fecha!);
      if (grupos.isEmpty || grupos.last.dia != d) {
        grupos.add(HistoricoGrupoDia(dia: d, traslados: <TrasladoEntity>[]));
      }
      grupos.last.traslados.add(t);
    }
    return grupos;
  }

  /// Mayúsculas y sin tildes, para buscar "lucia" y encontrar "LUCÍA"
  static String normalizar(String s) {
    const String con = 'ÁÉÍÓÚÜÀÈÌÒÙ';
    const String sin = 'AEIOUUAEIOU';
    final StringBuffer out = StringBuffer();
    for (final String c in s.trim().toUpperCase().split('')) {
      final int i = con.indexOf(c);
      out.write(i >= 0 ? sin[i] : c);
    }
    return out.toString();
  }

  // ───────────── Rangos y textos ─────────────

  /// Del día 1 del mes de [hoy] hasta [hoy]
  static ({DateTime desde, DateTime hasta}) mesEnCurso(DateTime hoy) =>
      (desde: DateTime(hoy.year, hoy.month), hasta: dia(hoy));

  /// Mes natural anterior a [hoy] completo
  static ({DateTime desde, DateTime hasta}) mesAnterior(DateTime hoy) =>
      (desde: DateTime(hoy.year, hoy.month - 1), hasta: DateTime(hoy.year, hoy.month, 0));

  /// "Noviembre"
  static String nombreMes(DateTime d) => _capitalizar(_meses[d.month - 1]);

  /// "1–8 dic 2026" / "28 nov – 8 dic 2026" / "8 dic 2026"
  static String etiquetaRango(DateTime desde, DateTime hasta) {
    final String fin = '${hasta.day} ${_mesCorto(hasta)} ${hasta.year}';
    if (dia(desde) == dia(hasta)) return fin;
    if (desde.year == hasta.year && desde.month == hasta.month) return '${desde.day}–$fin';
    final String anioDesde = desde.year == hasta.year ? '' : ' ${desde.year}';
    return '${desde.day} ${_mesCorto(desde)}$anioDesde – $fin';
  }

  /// "Total servicios en diciembre" si el rango cae en un mes; si no, "en el periodo"
  static String tituloResumen(DateTime desde, DateTime hasta) {
    if (desde.year == hasta.year && desde.month == hasta.month) {
      return 'Total servicios en ${_meses[desde.month - 1]}';
    }
    return 'Total servicios en el periodo';
  }

  /// "Lunes 7 dic · 6 servicios"
  static String tituloDia(DateTime d, int total) =>
      '${_diasSemana[d.weekday - 1]} ${d.day} ${_mesCorto(d)} · $total ${total == 1 ? 'servicio' : 'servicios'}';

  static String _mesCorto(DateTime d) => _meses[d.month - 1].substring(0, 3);

  static String _capitalizar(String s) => s[0].toUpperCase() + s.substring(1);

  /// Compara con los null al final
  static int _comparar(DateTime? a, DateTime? b) {
    if (a == null && b == null) return 0;
    if (a == null) return 1;
    if (b == null) return -1;
    return a.compareTo(b);
  }
}
