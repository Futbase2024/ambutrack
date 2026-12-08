import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_mobile/features/servicios/presentation/cubit/traslado_cronologia_cubit.dart';
import 'package:ambutrack_mobile/features/servicios/presentation/widgets/detalle/detalle_timeline.dart';
import 'package:flutter_test/flutter_test.dart';

HistorialEstadoEntity _cambio(String id, String estado, DateTime fecha) => HistorialEstadoEntity(
      id: id,
      trasladoId: 't1',
      estadoAnterior: null,
      estadoNuevo: estado,
      fechaCambio: fecha,
    );

void main() {
  test('la cronología queda en orden cronológico (más antiguo primero)', () {
    final List<HistorialEstadoEntity> r = TrasladoCronologiaCubit.ordenar(<HistorialEstadoEntity>[
      _cambio('c', 'en_origen', DateTime(2026, 12, 8, 15, 23)),
      _cambio('a', 'asignado', DateTime(2026, 12, 8, 15, 6)),
      _cambio('b', 'recibido_conductor', DateTime(2026, 12, 8, 15, 11)),
    ]);
    expect(r.map((HistorialEstadoEntity c) => c.id), <String>['a', 'b', 'c']);
  });

  test('cada paso del progreso toma la hora de su crona', () {
    final TrasladoEntity t = TrasladoEntity(
      id: 't1',
      estado: 'en_destino',
      fechaRecibidoConductor: DateTime(2026, 12, 8, 9, 0),
      fechaEnOrigen: DateTime(2026, 12, 8, 9, 20),
      fechaEnTransito: DateTime(2026, 12, 8, 9, 35),
      fechaEnDestino: DateTime(2026, 12, 8, 10, 5),
    );
    final List<DateTime?> horas = DetalleTimeline.horasPasos(t);
    expect(horas, hasLength(5));
    expect(horas[0], DateTime(2026, 12, 8, 9, 0));
    // "A bordo" usa saliendo_origen y, si no hay, en_transito
    expect(horas[2], DateTime(2026, 12, 8, 9, 35));
    expect(horas[3], DateTime(2026, 12, 8, 10, 5));
    expect(horas[4], isNull);
  });
}
