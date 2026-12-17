import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/export/gestion_report.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/vehiculos/widgets/gestion/flota_gestion_common.dart';
import 'package:ambutrack_web/features/vehiculos/widgets/gestion/vehiculo_gestion_edit_cells.dart';
import 'package:ambutrack_web/features/vehiculos/widgets/gestion/vehiculo_gestion_helpers.dart';
import 'package:ambutrack_web/features/vehiculos/widgets/gestion/vehiculo_km_anual.dart';
import 'package:flutter/material.dart';

// Las utilidades se reexportan para no cambiar los imports de quien ya usa este archivo
export 'vehiculo_gestion_helpers.dart';

/// Clave de la configuración de columnas guardada (la que se generaba con los títulos
/// originales, para conservar la configuración de cada usuario al añadir columnas)
const String kVehiculoGridLayoutKey =
    'grid:Matrícula|Marca|Año|Tipo|CAP|Silla eléc.|Soporte silla eléc.|Carros|Estado|Km|Próx. ITV|Caducidad';

/// Edición en la rejilla: recibe el vehículo con el cambio ya aplicado
typedef VehiculoInlineEdit = void Function(VehiculoEntity actualizado);

/// Columnas de la rejilla de vehículos (sin edición; para ordenar y exportar)
final List<GestionColumn<VehiculoEntity>> vehiculoGestionColumns = buildVehiculoGestionColumns();

/// Columnas de la rejilla de vehículos. Con [onEdit], CAP, silla eléctrica,
/// carros, estado y km se pueden cambiar en "modo edición".
List<GestionColumn<VehiculoEntity>> buildVehiculoGestionColumns({VehiculoInlineEdit? onEdit}) =>
    <GestionColumn<VehiculoEntity>>[
  GestionColumn<VehiculoEntity>(
    label: 'Matrícula',
    headerIcon: Icons.pin_outlined,
    width: 130,
    sortValue: (VehiculoEntity v) => v.matricula.toLowerCase(),
    cell: (VehiculoEntity v) => FlotaCellText(
      v.matricula,
      bold: true,
      color: v.estado == VehiculoEstado.baja ? AppColors.error : null,
    ),
    exportValue: (VehiculoEntity v) =>
        GestionCell(v.matricula, bold: true, color: v.estado == VehiculoEstado.baja ? AppColors.error : null),
    filterValue: (VehiculoEntity v) => v.matricula,
  ),
  GestionColumn<VehiculoEntity>(
    label: 'Nº bastidor',
    shortLabel: 'Bastidor',
    headerIcon: Icons.qr_code_2_outlined,
    minWidth: 190,
    hiddenByDefault: true,
    sortValue: (VehiculoEntity v) => v.numeroBastidor.toLowerCase(),
    cell: (VehiculoEntity v) => FlotaCellText(GestionFormatters.texto(v.numeroBastidor)),
    exportValue: (VehiculoEntity v) => v.numeroBastidor,
    filterValue: (VehiculoEntity v) => v.numeroBastidor,
  ),
  GestionColumn<VehiculoEntity>(
    label: 'Marca',
    headerIcon: Icons.factory_outlined,
    minWidth: 130,
    sortValue: (VehiculoEntity v) => v.marca.toLowerCase(),
    cell: (VehiculoEntity v) => FlotaCellText(GestionFormatters.texto(v.marca)),
    exportValue: (VehiculoEntity v) => v.marca,
    filterValue: (VehiculoEntity v) => v.marca,
  ),
  GestionColumn<VehiculoEntity>(
    label: 'Año',
    headerIcon: Icons.calendar_today_outlined,
    width: 100,
    sortValue: (VehiculoEntity v) => v.anioFabricacion,
    cell: (VehiculoEntity v) => FlotaCellText('${v.anioFabricacion}'),
    exportValue: (VehiculoEntity v) => '${v.anioFabricacion}',
    filterValue: (VehiculoEntity v) => '${v.anioFabricacion}',
  ),
  GestionColumn<VehiculoEntity>(
    label: 'Tipo',
    headerIcon: Icons.category_outlined,
    minWidth: 140,
    sortValue: (VehiculoEntity v) => v.tipoVehiculo.toLowerCase(),
    cell: (VehiculoEntity v) => FlotaCellText(GestionFormatters.texto(v.tipoVehiculo)),
    exportValue: (VehiculoEntity v) => v.tipoVehiculo,
    filterValue: (VehiculoEntity v) => v.tipoVehiculo,
    filterKind: GestionFilterKind.lista,
  ),
  GestionColumn<VehiculoEntity>(
    label: 'Clasif.',
    headerIcon: Icons.label_outline,
    alignment: Alignment.center,
    width: 100,
    sortValue: (VehiculoEntity v) => v.clasificacion ?? '',
    cell: (VehiculoEntity v) => FlotaCellText(GestionFormatters.texto(v.clasificacion), bold: true),
    exportValue: (VehiculoEntity v) => v.clasificacion,
    filterValue: (VehiculoEntity v) => v.clasificacion ?? '',
    filterKind: GestionFilterKind.lista,
  ),
  GestionColumn<VehiculoEntity>(
    label: 'CAP',
    headerIcon: Icons.badge_outlined,
    headerIconOnly: true,
    alignment: Alignment.center,
    width: 72,
    sortValue: (VehiculoEntity v) => v.requiereCap ? 1 : 0,
    cell: (VehiculoEntity v) => VehiculoFlagCell(value: v.requiereCap),
    exportValue: (VehiculoEntity v) => GestionCell.check(checked: v.requiereCap),
    filterValue: (VehiculoEntity v) => flotaSiNo(value: v.requiereCap),
    filterKind: GestionFilterKind.lista,
    onCellDoubleTap: onEdit == null
        ? null
        : (VehiculoEntity v) => onEdit(v.copyWith(requiereCap: !v.requiereCap)),
    editCell: onEdit == null
        ? null
        : (VehiculoEntity v) => VehiculoFlagEditCell(
              value: v.requiereCap,
              onChanged: (bool x) => onEdit(v.copyWith(requiereCap: x)),
            ),
  ),
  GestionColumn<VehiculoEntity>(
    label: 'Silla eléc.',
    headerIcon: Icons.stairs_outlined,
    headerIconOnly: true,
    alignment: Alignment.center,
    width: 72,
    sortValue: (VehiculoEntity v) => v.tieneSillaElectrica ? 1 : 0,
    cell: (VehiculoEntity v) => VehiculoFlagCell(value: v.tieneSillaElectrica),
    exportValue: (VehiculoEntity v) => GestionCell.check(checked: v.tieneSillaElectrica),
    filterValue: (VehiculoEntity v) => flotaSiNo(value: v.tieneSillaElectrica),
    filterKind: GestionFilterKind.lista,
    onCellDoubleTap: onEdit == null
        ? null
        : (VehiculoEntity v) => onEdit(v.copyWith(tieneSillaElectrica: !v.tieneSillaElectrica)),
    editCell: onEdit == null
        ? null
        : (VehiculoEntity v) => VehiculoFlagEditCell(
              value: v.tieneSillaElectrica,
              onChanged: (bool x) => onEdit(v.copyWith(tieneSillaElectrica: x)),
            ),
  ),
  GestionColumn<VehiculoEntity>(
    label: 'Soporte silla eléc.',
    headerIcon: Icons.chair_alt_outlined,
    headerIconOnly: true,
    alignment: Alignment.center,
    width: 72,
    sortValue: (VehiculoEntity v) => v.tieneSoporteSillaElectrica ? 1 : 0,
    cell: (VehiculoEntity v) => VehiculoFlagCell(value: v.tieneSoporteSillaElectrica),
    exportValue: (VehiculoEntity v) => GestionCell.check(checked: v.tieneSoporteSillaElectrica),
    filterValue: (VehiculoEntity v) => flotaSiNo(value: v.tieneSoporteSillaElectrica),
    filterKind: GestionFilterKind.lista,
    onCellDoubleTap: onEdit == null
        ? null
        : (VehiculoEntity v) => onEdit(v.copyWith(tieneSoporteSillaElectrica: !v.tieneSoporteSillaElectrica)),
    editCell: onEdit == null
        ? null
        : (VehiculoEntity v) => VehiculoFlagEditCell(
              value: v.tieneSoporteSillaElectrica,
              onChanged: (bool x) => onEdit(v.copyWith(tieneSoporteSillaElectrica: x)),
            ),
  ),
  GestionColumn<VehiculoEntity>(
    label: 'Carros',
    headerIcon: Icons.accessible_forward,
    headerIconOnly: true,
    alignment: Alignment.center,
    width: 80,
    sortValue: (VehiculoEntity v) => v.numeroCarros ?? 0,
    cell: (VehiculoEntity v) =>
        FlotaCellText(v.numeroCarros == null ? GestionFormatters.vacio : '${v.numeroCarros}'),
    exportValue: (VehiculoEntity v) => v.numeroCarros,
    filterValue: (VehiculoEntity v) => v.numeroCarros == null ? '' : '${v.numeroCarros}',
    filterKind: GestionFilterKind.lista,
    editCell: onEdit == null
        ? null
        : (VehiculoEntity v) => VehiculoCarrosEditCell(
              carros: v.numeroCarros,
              onChanged: (int n) => onEdit(v.copyWith(numeroCarros: n)),
            ),
  ),
  GestionColumn<VehiculoEntity>(
    label: 'Estado',
    headerIcon: Icons.toggle_on_outlined,
    minWidth: 150,
    sortValue: (VehiculoEntity v) => v.estado.index,
    cell: (VehiculoEntity v) => VehiculoEstadoDot(estado: v.estado),
    exportValue: (VehiculoEntity v) =>
        GestionCell.dot(vehiculoEstadoLabel(v.estado), color: vehiculoEstadoColor(v.estado)),
    filterValue: (VehiculoEntity v) => vehiculoEstadoLabel(v.estado),
    filterKind: GestionFilterKind.lista,
    editCell: onEdit == null
        ? null
        : (VehiculoEntity v) => VehiculoEstadoEditCell(
              estado: v.estado,
              onChanged: (VehiculoEstado e) => onEdit(v.copyWith(estado: e)),
            ),
  ),
  GestionColumn<VehiculoEntity>(
    label: 'Km',
    headerIcon: Icons.speed,
    alignment: Alignment.centerRight,
    width: 120,
    sortValue: (VehiculoEntity v) => v.kmActual ?? -1,
    cell: (VehiculoEntity v) => FlotaCellText(flotaKm(v.kmActual)),
    exportValue: (VehiculoEntity v) => v.kmActual?.round(),
    filterValue: (VehiculoEntity v) => v.kmActual == null ? '' : flotaKm(v.kmActual),
    editCell: onEdit == null
        ? null
        : (VehiculoEntity v) => GestionInlineTextCell(
              value: v.kmActual == null ? '' : '${v.kmActual!.round()}',
              numeric: true,
              textAlign: TextAlign.end,
              hint: 'Km',
              onSubmitted: (String t) {
                final int? km = int.tryParse(t);
                if (km != null) {
                  onEdit(v.copyWith(kmActual: km.toDouble()));
                }
              },
            ),
  ),
  vehiculoKmAnualColumn(),
  GestionColumn<VehiculoEntity>(
    label: 'Próx. ITV',
    headerIcon: Icons.fact_check_outlined,
    width: 140,
    sortValue: (VehiculoEntity v) => v.proximaItv.millisecondsSinceEpoch,
    cell: (VehiculoEntity v) => VehiculoFechaVencimiento(fecha: v.proximaItv),
    exportValue: (VehiculoEntity v) => vehiculoVencimientoCell(v.proximaItv),
    filterValue: (VehiculoEntity v) => vehiculoItvSituacion(v.proximaItv),
    filterKind: GestionFilterKind.lista,
  ),
  GestionColumn<VehiculoEntity>(
    label: 'Caducidad',
    headerIcon: Icons.event_busy_outlined,
    width: 140,
    sortValue: (VehiculoEntity v) => v.fechaCaducidad?.millisecondsSinceEpoch ?? 0,
    cell: (VehiculoEntity v) => VehiculoFechaVencimiento(fecha: v.fechaCaducidad),
    exportValue: (VehiculoEntity v) => vehiculoVencimientoCell(v.fechaCaducidad),
    filterValue: (VehiculoEntity v) => vehiculoCaducidadSituacion(v.fechaCaducidad),
    filterKind: GestionFilterKind.lista,
  ),
];
