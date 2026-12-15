import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/gestion/taller_gestion_columns.dart';
import 'package:material_ui/material_ui.dart';

/// Filtro rápido por situación del stock
enum RepuestoStockFiltro { todos, bajoMinimo, agotados, revisar, inactivos }

extension RepuestoStockFiltroLabel on RepuestoStockFiltro {
  String get label {
    switch (this) {
      case RepuestoStockFiltro.todos:
        return 'Todos';
      case RepuestoStockFiltro.bajoMinimo:
        return 'Bajo mínimo';
      case RepuestoStockFiltro.agotados:
        return 'Sin stock';
      case RepuestoStockFiltro.revisar:
        return 'Por revisar';
      case RepuestoStockFiltro.inactivos:
        return 'Inactivos';
    }
  }
}

/// Color de cada familia de repuesto
Color familiaRepuestoColor(FamiliaRepuesto familia) {
  switch (familia) {
    case FamiliaRepuesto.frenos:
      return AppColors.error;
    case FamiliaRepuesto.embrague:
      return AppColors.highPriority;
    case FamiliaRepuesto.correas:
      return AppColors.warning;
    case FamiliaRepuesto.lubricantesFiltros:
      return AppColors.mediumPriority;
    case FamiliaRepuesto.electricidad:
      return AppColors.info;
    case FamiliaRepuesto.climatizacion:
      return AppColors.primaryLight;
    case FamiliaRepuesto.carroceria:
      return AppColors.primary;
    case FamiliaRepuesto.motor:
      return AppColors.secondary;
    case FamiliaRepuesto.suspension:
      return AppColors.secondaryDark;
    case FamiliaRepuesto.otros:
      return AppColors.inactive;
  }
}

/// Color del stock según su situación
Color repuestoStockColor(RepuestoTallerEntity r) {
  if (r.agotado) {
    return AppColors.error;
  }
  return r.bajoMinimo ? AppColors.warning : AppColors.success;
}

/// Celda de stock (número coloreado según situación)
class RepuestoStockCell extends StatelessWidget {
  const RepuestoStockCell({required this.repuesto, super.key});

  final RepuestoTallerEntity repuesto;

  @override
  Widget build(BuildContext context) {
    return Text(
      '${repuesto.stockActual}',
      style: TextStyle(fontWeight: FontWeight.w700, color: repuestoStockColor(repuesto)),
    );
  }
}

/// Columnas de la rejilla del catálogo de repuestos
final List<GestionColumn<RepuestoTallerEntity>> repuestoTallerColumns = <GestionColumn<RepuestoTallerEntity>>[
  GestionColumn<RepuestoTallerEntity>(
    label: 'Código',
    flex: 2,
    sortValue: (RepuestoTallerEntity r) => (r.codigo ?? '').toLowerCase(),
    cell: (RepuestoTallerEntity r) => TallerCellText(GestionFormatters.texto(r.codigo)),
  ),
  GestionColumn<RepuestoTallerEntity>(
    label: 'Nombre',
    flex: 4,
    sortValue: (RepuestoTallerEntity r) => r.nombre.toLowerCase(),
    cell: (RepuestoTallerEntity r) => TallerCellText(r.nombre, bold: true),
  ),
  GestionColumn<RepuestoTallerEntity>(
    label: 'Familia',
    flex: 2,
    sortValue: (RepuestoTallerEntity r) => r.familia.displayName,
    filterValue: (RepuestoTallerEntity r) => r.familia.displayName,
    cell: (RepuestoTallerEntity r) =>
        GestionDotLabel(label: r.familia.displayName, color: familiaRepuestoColor(r.familia)),
  ),
  GestionColumn<RepuestoTallerEntity>(
    label: 'Stock',
    width: 80,
    sortValue: (RepuestoTallerEntity r) => r.stockActual,
    cell: (RepuestoTallerEntity r) => RepuestoStockCell(repuesto: r),
  ),
  GestionColumn<RepuestoTallerEntity>(
    label: 'Mínimo',
    width: 80,
    sortValue: (RepuestoTallerEntity r) => r.stockMinimo,
    cell: (RepuestoTallerEntity r) => TallerCellText('${r.stockMinimo}'),
  ),
  GestionColumn<RepuestoTallerEntity>(
    label: 'Ubicación',
    flex: 2,
    sortValue: (RepuestoTallerEntity r) => (r.ubicacion ?? '').toLowerCase(),
    filterValue: (RepuestoTallerEntity r) => r.ubicacion ?? '',
    cell: (RepuestoTallerEntity r) => TallerCellText(GestionFormatters.texto(r.ubicacion)),
  ),
  GestionColumn<RepuestoTallerEntity>(
    label: 'Precio',
    width: 100,
    sortValue: (RepuestoTallerEntity r) => r.precioUnitario ?? 0,
    cell: (RepuestoTallerEntity r) => TallerCellText(
      r.precioUnitario == null ? GestionFormatters.vacio : GestionFormatters.moneda(r.precioUnitario!),
    ),
  ),
  GestionColumn<RepuestoTallerEntity>(
    label: 'Estado',
    width: 100,
    sortValue: (RepuestoTallerEntity r) => r.activo ? 0 : 1,
    filterValue: (RepuestoTallerEntity r) => r.activo ? 'Activo' : 'Inactivo',
    cell: (RepuestoTallerEntity r) => TallerEstadoDot(activo: r.activo),
  ),
];

bool _cumpleStock(RepuestoTallerEntity r, RepuestoStockFiltro filtro) {
  switch (filtro) {
    case RepuestoStockFiltro.todos:
      return true;
    case RepuestoStockFiltro.bajoMinimo:
      return r.activo && r.bajoMinimo;
    case RepuestoStockFiltro.agotados:
      return r.activo && r.agotado;
    case RepuestoStockFiltro.revisar:
      return r.pendienteRevision;
    case RepuestoStockFiltro.inactivos:
      return !r.activo;
  }
}

/// Filtra por texto (código, nombre, descripción, ubicación), familia y situación del stock
List<RepuestoTallerEntity> filtrarRepuestos(
  List<RepuestoTallerEntity> repuestos, {
  required String query,
  required FamiliaRepuesto? familia,
  required RepuestoStockFiltro stock,
}) {
  final String q = query.trim().toLowerCase();
  return repuestos.where((RepuestoTallerEntity r) {
    final bool texto = q.isEmpty ||
        r.nombre.toLowerCase().contains(q) ||
        (r.codigo?.toLowerCase().contains(q) ?? false) ||
        (r.descripcion?.toLowerCase().contains(q) ?? false) ||
        (r.ubicacion?.toLowerCase().contains(q) ?? false);
    return texto && (familia == null || r.familia == familia) && _cumpleStock(r, stock);
  }).toList();
}

/// Resumen para la barra de estado
List<String> resumenRepuestos(List<RepuestoTallerEntity> todos, int filtrados) {
  final Iterable<RepuestoTallerEntity> activos = todos.where((RepuestoTallerEntity r) => r.activo);
  return <String>[
    if (filtrados == todos.length) '${todos.length} registros' else '$filtrados de ${todos.length} registros',
    '${activos.length} activos',
    'Sin stock ${activos.where((RepuestoTallerEntity r) => r.agotado).length}',
    'Bajo mínimo ${activos.where((RepuestoTallerEntity r) => r.bajoMinimo).length}',
    'Por revisar ${todos.where((RepuestoTallerEntity r) => r.pendienteRevision).length}',
  ];
}

/// Imprime el listado filtrado del catálogo
Future<void> imprimirRepuestos(List<RepuestoTallerEntity> repuestos) {
  return GestionPrint.listado(
    title: 'Catálogo de Repuestos del Taller',
    headers: const <String>['Código', 'Nombre', 'Familia', 'Stock', 'Mínimo', 'Ubicación', 'Precio', 'Estado'],
    rows: repuestos
        .map(
          (RepuestoTallerEntity r) => <String>[
            GestionFormatters.texto(r.codigo),
            r.nombre,
            r.familia.displayName,
            '${r.stockActual}',
            '${r.stockMinimo}',
            GestionFormatters.texto(r.ubicacion),
            if (r.precioUnitario == null) GestionFormatters.vacio else GestionFormatters.moneda(r.precioUnitario!),
            if (r.activo) 'Activo' else 'Inactivo',
          ],
        )
        .toList(),
  );
}
