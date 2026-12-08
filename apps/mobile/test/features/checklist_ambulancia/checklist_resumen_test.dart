import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_mobile/features/checklist_ambulancia/domain/services/checklist_resumen.dart';
import 'package:flutter_test/flutter_test.dart';

ChecklistVehiculoEntity _c(String id, DateTime fecha, {TipoChecklist tipo = TipoChecklist.preServicio, int aus = 0}) =>
    ChecklistVehiculoEntity(
      id: id,
      vehiculoId: 'v1',
      realizadoPor: 'u1',
      realizadoPorNombre: 'Juan',
      fechaRealizacion: fecha,
      tipo: tipo,
      kilometraje: 0,
      items: const <ItemChecklistEntity>[],
      itemsPresentes: 42 - aus,
      itemsAusentes: aus,
      checklistCompleto: aus == 0,
      empresaId: 'e1',
      createdAt: fecha,
    );

void main() {
  final DateTime ahora = DateTime(2026, 12, 8, 12);

  group('ChecklistResumen.deHoy', () {
    test('null si no hay pre-servicio hoy (ayer u otro tipo no cuentan)', () {
      final List<ChecklistVehiculoEntity> lista = <ChecklistVehiculoEntity>[
        _c('ayer', DateTime(2026, 12, 7, 7)),
        _c('post', DateTime(2026, 12, 8, 20), tipo: TipoChecklist.postServicio),
      ];
      expect(ChecklistResumen.deHoy(lista, ahora), isNull);
    });

    test('devuelve el pre-servicio más reciente de hoy', () {
      final List<ChecklistVehiculoEntity> lista = <ChecklistVehiculoEntity>[
        _c('temprano', DateTime(2026, 12, 8, 6)),
        _c('tarde', DateTime(2026, 12, 8, 9)),
      ];
      expect(ChecklistResumen.deHoy(lista, ahora)?.id, 'tarde');
    });
  });

  test('porcentajeOk redondea hacia abajo y esCorrecto según ausentes', () {
    final ChecklistVehiculoEntity conFaltas = _c('a', ahora, aus: 3);
    expect(ChecklistResumen.porcentajeOk(conFaltas), 92);
    expect(ChecklistResumen.esCorrecto(conFaltas), isFalse);
    expect(ChecklistResumen.porcentajeOk(_c('b', ahora)), 100);
  });

  test('fechaHora con año y hora', () {
    expect(ChecklistResumen.fechaHora(DateTime(2026, 12, 7, 7, 8)), '7 dic 2026 · 07:08');
  });
}
