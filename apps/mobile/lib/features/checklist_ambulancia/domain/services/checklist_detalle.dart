import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';

/// Recuento de resultados de un checklist (los "no aplica" no cuentan)
class ChecklistConteo {
  const ChecklistConteo({required this.ok, required this.faltas, required this.danados});

  final int ok;
  final int faltas;
  final int danados;

  int get total => ok + faltas + danados;
  int get incidencias => faltas + danados;
}

/// Reglas de la pantalla de detalle de checklist
///
/// - Las incidencias (falta o dañado) van primero: dañados antes que faltas y,
///   dentro de cada grupo, por el orden de la plantilla.
/// - El resto de elementos se agrupa por categoría en orden de aparición.
class ChecklistDetalle {
  const ChecklistDetalle._();

  static ChecklistConteo conteo(List<ItemChecklistEntity> items) {
    int ok = 0;
    int faltas = 0;
    int danados = 0;
    for (final ItemChecklistEntity i in items) {
      switch (i.resultado) {
        case ResultadoItem.presente:
          ok++;
        case ResultadoItem.ausente:
          faltas++;
        case ResultadoItem.danado:
          danados++;
        case ResultadoItem.noAplica:
          break;
      }
    }
    return ChecklistConteo(ok: ok, faltas: faltas, danados: danados);
  }

  static List<ItemChecklistEntity> incidencias(List<ItemChecklistEntity> items) {
    final List<ItemChecklistEntity> lista = items.where((ItemChecklistEntity i) => i.resultado.esIncidencia).toList()
      ..sort((ItemChecklistEntity a, ItemChecklistEntity b) {
        final int porGravedad = _peso(a.resultado).compareTo(_peso(b.resultado));
        return porGravedad != 0 ? porGravedad : a.orden.compareTo(b.orden);
      });
    return lista;
  }

  static Map<CategoriaChecklist, List<ItemChecklistEntity>> restoPorCategoria(List<ItemChecklistEntity> items) {
    final Map<CategoriaChecklist, List<ItemChecklistEntity>> grupos = <CategoriaChecklist, List<ItemChecklistEntity>>{};
    for (final ItemChecklistEntity i in items) {
      if (i.resultado.esIncidencia) continue;
      grupos.putIfAbsent(i.categoria, () => <ItemChecklistEntity>[]).add(i);
    }
    return grupos;
  }

  static int _peso(ResultadoItem r) => r == ResultadoItem.danado ? 0 : 1;
}
