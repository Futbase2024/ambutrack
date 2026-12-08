import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_mobile/features/checklist_ambulancia/domain/services/checklist_detalle.dart';
import 'package:flutter_test/flutter_test.dart';

ItemChecklistEntity _i(String id, ResultadoItem r, {int orden = 0, CategoriaChecklist cat = CategoriaChecklist.documentacion}) =>
    ItemChecklistEntity(
      id: id,
      checklistId: 'c1',
      categoria: cat,
      itemNombre: id,
      resultado: r,
      orden: orden,
      createdAt: DateTime(2026, 12, 8),
    );

void main() {
  final List<ItemChecklistEntity> items = <ItemChecklistEntity>[
    _i('a', ResultadoItem.presente, orden: 1, cat: CategoriaChecklist.equipoEmergencia),
    _i('b', ResultadoItem.ausente, orden: 2),
    _i('c', ResultadoItem.danado, orden: 5),
    _i('d', ResultadoItem.noAplica, orden: 3),
    _i('e', ResultadoItem.ausente, orden: 1),
    _i('f', ResultadoItem.presente, orden: 4),
  ];

  test('conteo ignora los "no aplica"', () {
    final ChecklistConteo c = ChecklistDetalle.conteo(items);
    expect((c.ok, c.faltas, c.danados, c.total, c.incidencias), (2, 2, 1, 5, 3));
  });

  test('incidencias: dañados primero y luego por orden de plantilla', () {
    expect(ChecklistDetalle.incidencias(items).map((ItemChecklistEntity i) => i.id), <String>['c', 'e', 'b']);
  });

  test('resto agrupado por categoría en orden de aparición, sin incidencias', () {
    final Map<CategoriaChecklist, List<ItemChecklistEntity>> resto = ChecklistDetalle.restoPorCategoria(items);
    expect(resto.keys, <CategoriaChecklist>[CategoriaChecklist.equipoEmergencia, CategoriaChecklist.documentacion]);
    expect(resto[CategoriaChecklist.documentacion]!.map((ItemChecklistEntity i) => i.id), <String>['d', 'f']);
  });
}
