import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_mobile/features/vehiculo/domain/historial/evento_historial.dart';
import 'package:ambutrack_mobile/features/vehiculo/domain/historial/historial_eventos_builder.dart';
import 'package:flutter_test/flutter_test.dart';

final DateTime _ahora = DateTime(2026, 12, 8, 12);

ChecklistVehiculoEntity _checklist({int ausentes = 0, String? obs}) => ChecklistVehiculoEntity(
      id: 'c1',
      vehiculoId: 'v1',
      realizadoPor: 'u1',
      realizadoPorNombre: 'Juan Pérez',
      fechaRealizacion: DateTime(2026, 12, 8, 7, 5),
      tipo: TipoChecklist.preServicio,
      kilometraje: 1000,
      items: const <ItemChecklistEntity>[],
      itemsPresentes: 10 - ausentes,
      itemsAusentes: ausentes,
      checklistCompleto: ausentes == 0,
      observacionesGenerales: obs,
      empresaId: 'e1',
      createdAt: DateTime(2026, 12, 8),
    );

IncidenciaVehiculoEntity _incidencia({DateTime? resuelta, String? solucion, String? taller}) =>
    IncidenciaVehiculoEntity(
      id: 'i1',
      vehiculoId: 'v1',
      reportadoPor: 'u2',
      reportadoPorNombre: 'Laura Gómez',
      fechaReporte: DateTime(2026, 12, 3, 14, 20),
      tipo: TipoIncidencia.electrica,
      prioridad: PrioridadIncidencia.media,
      estado: resuelta == null ? EstadoIncidencia.reportada : EstadoIncidencia.resuelta,
      titulo: 'Luz prioritaria',
      descripcion: 'Fallo intermitente',
      fechaResolucion: resuelta,
      solucionAplicada: solucion,
      tallerResponsable: taller,
      empresaId: 'e1',
      createdAt: DateTime(2026, 12, 3),
    );

ItvRevisionEntity _itv({
  required DateTime fecha,
  TipoItvRevision tipo = TipoItvRevision.itv,
  EstadoItvRevision estado = EstadoItvRevision.realizada,
}) =>
    ItvRevisionEntity(
      id: 'r-${fecha.toIso8601String()}',
      createdAt: fecha,
      updatedAt: fecha,
      vehiculoId: 'v1',
      fecha: fecha,
      tipo: tipo,
      resultado: ResultadoItvRevision.favorable,
      kmVehiculo: 140000,
      taller: 'Estación ITV Alcobendas',
      estado: estado,
    );

List<EventoHistorial> _construir({
  List<ChecklistVehiculoEntity> checklists = const <ChecklistVehiculoEntity>[],
  List<IncidenciaVehiculoEntity> incidencias = const <IncidenciaVehiculoEntity>[],
  List<ItvRevisionEntity> itv = const <ItvRevisionEntity>[],
}) =>
    HistorialEventosBuilder.construir(
      checklists: checklists,
      incidencias: incidencias,
      itvRevisiones: itv,
      ahora: _ahora,
    );

void main() {
  group('HistorialEventosBuilder', () {
    test('checklist: autor en mayúsculas, resumen y enlace al detalle', () {
      final EventoHistorial e =
          _construir(checklists: <ChecklistVehiculoEntity>[_checklist(ausentes: 2, obs: 'OK')]).single;
      expect(e.tipo, TipoEventoHistorial.checklist);
      expect(e.titulo, 'Checklist pre-servicio');
      expect(e.autor, 'JUAN PÉREZ');
      expect(e.descripcion, '2 de 10 elementos ausentes. OK');
      expect(e.checklistId, 'c1');
    });

    test('incidencia sin resolver solo genera la avería', () {
      final List<EventoHistorial> eventos = _construir(incidencias: <IncidenciaVehiculoEntity>[_incidencia()]);
      expect(eventos.map((EventoHistorial e) => e.tipo), <TipoEventoHistorial>[TipoEventoHistorial.averia]);
      expect(eventos.single.descripcion, 'Luz prioritaria. Fallo intermitente');
      expect(eventos.single.autor, 'LAURA GÓMEZ');
    });

    test('incidencia resuelta genera también la reparación en su fecha', () {
      final List<EventoHistorial> eventos = _construir(
        incidencias: <IncidenciaVehiculoEntity>[
          _incidencia(resuelta: DateTime(2026, 12, 4, 16, 40), solucion: 'Cambio de baliza', taller: 'Taller Norte'),
        ],
      );
      final EventoHistorial reparacion = eventos.first;
      expect(reparacion.tipo, TipoEventoHistorial.reparacion);
      expect(reparacion.fecha, DateTime(2026, 12, 4, 16, 40));
      expect(reparacion.autor, 'TALLER NORTE');
      expect(reparacion.descripcion, 'Cambio de baliza');
    });

    test('ITV y revisiones: excluye pendientes y futuras; las no ITV son revisión', () {
      final List<EventoHistorial> eventos = _construir(
        itv: <ItvRevisionEntity>[
          _itv(fecha: DateTime(2026, 7, 15)),
          _itv(fecha: DateTime(2026, 11, 20), tipo: TipoItvRevision.revisionTecnica),
          _itv(fecha: DateTime(2026, 10, 1), estado: EstadoItvRevision.pendiente),
          _itv(fecha: DateTime(2027, 1, 10)),
        ],
      );
      expect(eventos.map((EventoHistorial e) => e.tipo), <TipoEventoHistorial>[
        TipoEventoHistorial.revision,
        TipoEventoHistorial.itv,
      ]);
      expect(eventos.last.conHora, isFalse);
      expect(eventos.last.descripcion, 'Resultado favorable.');
    });

    test('ordena de más reciente a más antiguo', () {
      final List<EventoHistorial> eventos = _construir(
        checklists: <ChecklistVehiculoEntity>[_checklist()],
        incidencias: <IncidenciaVehiculoEntity>[_incidencia()],
        itv: <ItvRevisionEntity>[_itv(fecha: DateTime(2026, 7, 15))],
      );
      expect(eventos.map((EventoHistorial e) => e.tipo), <TipoEventoHistorial>[
        TipoEventoHistorial.checklist,
        TipoEventoHistorial.averia,
        TipoEventoHistorial.itv,
      ]);
    });
  });

  group('HistorialFormato', () {
    final DateTime hoy = DateTime(2026, 12, 8);

    test('fecha con hora del año en curso', () {
      expect(HistorialFormato.fechaEvento(DateTime(2026, 12, 8, 7, 5), conHora: true, hoy: hoy), '8 dic · 07:05');
    });

    test('fecha sin hora de otro año incluye el año', () {
      expect(HistorialFormato.fechaEvento(DateTime(2025, 7, 15), conHora: false, hoy: hoy), '15 jul 2025');
    });
  });
}
