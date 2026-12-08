import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

import 'evento_historial.dart';

/// Convierte checklists, averías e ITV/revisiones en la línea de tiempo del
/// vehículo, de la más reciente a la más antigua.
///
/// - Avería: cada incidencia del vehículo, en su fecha de reporte.
/// - Reparación: las incidencias resueltas, en su fecha de resolución.
/// - ITV / Revisión: registros de `titv_revisiones` ya hechos (no los
///   pendientes ni los de fecha futura); los que no son ITV cuentan como revisión.
class HistorialEventosBuilder {
  const HistorialEventosBuilder._();

  static List<EventoHistorial> construir({
    required List<ChecklistVehiculoEntity> checklists,
    required List<IncidenciaVehiculoEntity> incidencias,
    required List<ItvRevisionEntity> itvRevisiones,
    required DateTime ahora,
  }) {
    final List<EventoHistorial> eventos = <EventoHistorial>[
      ...checklists.map(_desdeChecklist),
      ...incidencias.map(_desdeAveria),
      for (final IncidenciaVehiculoEntity i in incidencias)
        if (i.fechaResolucion != null) _desdeReparacion(i, i.fechaResolucion!),
      for (final ItvRevisionEntity r in itvRevisiones)
        if (r.estado != EstadoItvRevision.pendiente && !r.fecha.isAfter(ahora)) _desdeItvRevision(r),
    ]..sort((EventoHistorial a, EventoHistorial b) => b.fecha.compareTo(a.fecha));
    return eventos;
  }

  static EventoHistorial _desdeChecklist(ChecklistVehiculoEntity c) {
    final int total = c.itemsPresentes + c.itemsAusentes;
    final String resumen = c.itemsAusentes == 0
        ? 'Completado sin ausencias ($total elementos).'
        : '${c.itemsAusentes} de $total elementos ausentes.';
    final String? observaciones = _texto(c.observacionesGenerales);
    return EventoHistorial(
      tipo: TipoEventoHistorial.checklist,
      fecha: c.fechaRealizacion.toLocal(),
      titulo: 'Checklist ${c.tipo.nombre.toLowerCase()}',
      autor: _mayusculas(c.realizadoPorNombre),
      descripcion: observaciones == null ? resumen : '$resumen $observaciones',
      checklistId: c.id,
    );
  }

  static EventoHistorial _desdeAveria(IncidenciaVehiculoEntity i) {
    final String titulo = i.titulo.trim();
    final String? detalle = _texto(i.descripcion);
    final String descripcion = detalle == null || detalle == titulo ? titulo : '$titulo. $detalle';
    return EventoHistorial(
      tipo: TipoEventoHistorial.averia,
      fecha: i.fechaReporte.toLocal(),
      titulo: 'Avería reportada',
      autor: _mayusculas(i.reportadoPorNombre),
      descripcion: descripcion,
    );
  }

  static EventoHistorial _desdeReparacion(IncidenciaVehiculoEntity i, DateTime fechaResolucion) {
    return EventoHistorial(
      tipo: TipoEventoHistorial.reparacion,
      fecha: fechaResolucion.toLocal(),
      titulo: 'Reparación completada',
      autor: _mayusculas(i.tallerResponsable),
      descripcion: _texto(i.solucionAplicada) ?? 'Avería resuelta: ${i.titulo.trim()}',
    );
  }

  static EventoHistorial _desdeItvRevision(ItvRevisionEntity r) {
    final bool esItv = r.tipo == TipoItvRevision.itv;
    final List<String> partes = <String>[
      if (r.resultado != ResultadoItvRevision.pendiente) 'Resultado ${r.resultado.displayName.toLowerCase()}.',
      if (_texto(r.observaciones) case final String obs) obs,
      if (r.fechaVencimiento case final DateTime vence) 'Válida hasta ${HistorialFormato.fecha(vence.toLocal())}.',
    ];
    return EventoHistorial(
      tipo: esItv ? TipoEventoHistorial.itv : TipoEventoHistorial.revision,
      fecha: r.fecha,
      conHora: false,
      titulo: esItv ? 'Inspección ITV' : r.tipo.displayName,
      autor: _mayusculas(r.taller),
      descripcion: partes.isEmpty ? 'Sin observaciones.' : partes.join(' '),
    );
  }

  static String? _texto(String? valor) {
    final String? limpio = valor?.trim();
    return limpio == null || limpio.isEmpty ? null : limpio;
  }

  static String? _mayusculas(String? valor) => _texto(valor)?.toUpperCase();
}

/// Formato de fechas del historial: "8 dic · 07:05", con año si no es el actual.
class HistorialFormato {
  const HistorialFormato._();

  static const List<String> _meses = <String>[
    'ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic', //
  ];

  /// "15 jul" o "15 jul 2025" si es de otro año que [hoy].
  static String fecha(DateTime f, {DateTime? hoy}) {
    final DateTime referencia = hoy ?? DateTime.now();
    final String base = '${f.day} ${_meses[f.month - 1]}';
    return f.year == referencia.year ? base : '$base ${f.year}';
  }

  /// "8 dic · 07:05" (sin hora si [conHora] es false).
  static String fechaEvento(DateTime f, {required bool conHora, DateTime? hoy}) {
    final String dia = fecha(f, hoy: hoy);
    if (!conHora) return dia;
    final String hh = f.hour.toString().padLeft(2, '0');
    final String mm = f.minute.toString().padLeft(2, '0');
    return '$dia · $hh:$mm';
  }
}
