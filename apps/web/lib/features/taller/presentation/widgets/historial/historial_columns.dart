import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/taller/presentation/bloc/historial_entrada.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/consulta/taller_consulta_common.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/gestion/taller_gestion_columns.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/gestion/taller_gestion_common.dart';
import 'package:material_ui/material_ui.dart';

/// Filtro de estado: realizadas (por defecto)
const String historialEstadoTerminadas = 'terminadas';

/// Filtro de estado: solo anuladas / canceladas
const String historialEstadoAnuladas = 'anuladas';

/// Filtro de estado: todo el historial
const String historialEstadoTodas = 'todas';

/// Opciones del filtro de estado
const Map<String, String> historialEstadoOptions = <String, String>{
  historialEstadoTerminadas: 'Realizadas',
  historialEstadoAnuladas: 'Anuladas / canceladas',
  historialEstadoTodas: 'Todas',
};

/// Opciones del filtro de tipo
final Map<String, String> historialTipoOptions = <String, String>{
  tallerFiltroTodos: 'Todos',
  for (final HistorialTipo t in HistorialTipo.values) t.name: t.displayName,
};

/// Color de cada tipo de entrada
Color historialTipoColor(HistorialTipo t) {
  switch (t) {
    case HistorialTipo.reparacion:
      return AppColors.primary;
    case HistorialTipo.mantenimiento:
      return AppColors.success;
    case HistorialTipo.itv:
      return AppColors.info;
  }
}

String _dias(HistorialEntrada e) {
  final int? d = e.dias;
  return d == null ? GestionFormatters.vacio : '$d d';
}

/// Criterios de filtrado del historial
class HistorialFiltro {
  const HistorialFiltro({
    this.query = '',
    this.estado = historialEstadoTerminadas,
    this.tipo = tallerFiltroTodos,
    this.vehiculo = tallerFiltroTodos,
    this.taller = tallerFiltroTodos,
    this.rango,
  });

  final String query;
  final String estado;
  final String tipo;
  final String vehiculo;
  final String taller;

  /// Rango sobre la fecha de salida (o de entrada si no hay salida)
  final DateTimeRange? rango;

  bool get activo =>
      query.isNotEmpty ||
      estado != historialEstadoTerminadas ||
      tipo.isNotEmpty ||
      vehiculo.isNotEmpty ||
      taller.isNotEmpty ||
      rango != null;

  HistorialFiltro copyWith({
    String? query,
    String? estado,
    String? tipo,
    String? vehiculo,
    String? taller,
    DateTimeRange? rango,
    bool clearRango = false,
  }) {
    return HistorialFiltro(
      query: query ?? this.query,
      estado: estado ?? this.estado,
      tipo: tipo ?? this.tipo,
      vehiculo: vehiculo ?? this.vehiculo,
      taller: taller ?? this.taller,
      rango: clearRango ? null : rango ?? this.rango,
    );
  }

  bool _estadoOk(HistorialSituacion s) {
    switch (estado) {
      case historialEstadoTodas:
        return true;
      case historialEstadoAnuladas:
        return s == HistorialSituacion.anulada;
      default:
        return s == HistorialSituacion.terminada;
    }
  }

  bool matches(HistorialEntrada e) {
    final String q = query.trim().toLowerCase();
    final bool texto =
        q.isEmpty ||
        (e.referencia?.toLowerCase().contains(q) ?? false) ||
        (e.vehiculoMatricula?.toLowerCase().contains(q) ?? false) ||
        (e.taller?.toLowerCase().contains(q) ?? false) ||
        e.concepto.toLowerCase().contains(q) ||
        (e.orden?.diagnostico?.toLowerCase().contains(q) ?? false) ||
        (e.mantenimiento?.descripcion.toLowerCase().contains(q) ?? false);
    return texto &&
        _estadoOk(e.situacion) &&
        (tipo.isEmpty || e.tipo.name == tipo) &&
        (vehiculo.isEmpty || e.vehiculoMatricula == vehiculo) &&
        (taller.isEmpty || e.taller == taller) &&
        tallerEnRango(e.fechaSalida ?? e.fechaEntrada, rango);
  }
}

/// Columnas de la rejilla del historial (índice 7 = Salida, orden por defecto)
final List<GestionColumn<HistorialEntrada>> historialColumns = <GestionColumn<HistorialEntrada>>[
  GestionColumn<HistorialEntrada>(
    label: 'Tipo',
    width: 140,
    sortValue: (HistorialEntrada e) => e.tipo.index,
    filterValue: (HistorialEntrada e) => e.tipo.displayName,
    cell: (HistorialEntrada e) => GestionDotLabel(label: e.tipo.displayName, color: historialTipoColor(e.tipo)),
  ),
  GestionColumn<HistorialEntrada>(
    label: 'Referencia',
    flex: 2,
    sortValue: (HistorialEntrada e) => e.referencia ?? '',
    cell: (HistorialEntrada e) => TallerCellText(GestionFormatters.texto(e.referencia), bold: true),
  ),
  GestionColumn<HistorialEntrada>(
    label: 'Vehículo',
    flex: 2,
    sortValue: (HistorialEntrada e) => (e.vehiculoMatricula ?? '').toLowerCase(),
    filterValue: (HistorialEntrada e) => e.vehiculoMatricula ?? '',
    cell: (HistorialEntrada e) => TallerCellText(GestionFormatters.texto(e.vehiculoMatricula)),
  ),
  GestionColumn<HistorialEntrada>(
    label: 'Taller',
    flex: 3,
    sortValue: (HistorialEntrada e) => (e.taller ?? '').toLowerCase(),
    filterValue: (HistorialEntrada e) => e.taller ?? '',
    cell: (HistorialEntrada e) => TallerCellText(GestionFormatters.texto(e.taller)),
  ),
  GestionColumn<HistorialEntrada>(
    label: 'Concepto',
    flex: 3,
    sortValue: (HistorialEntrada e) => e.concepto,
    filterValue: (HistorialEntrada e) => e.concepto,
    cell: (HistorialEntrada e) => TallerCellText(e.concepto),
  ),
  GestionColumn<HistorialEntrada>(
    label: 'Estado',
    flex: 2,
    sortValue: (HistorialEntrada e) => e.estadoTexto,
    filterValue: (HistorialEntrada e) => e.estadoTexto,
    cell: (HistorialEntrada e) => GestionDotLabel(
      label: e.estadoTexto,
      color: e.situacion == HistorialSituacion.anulada ? AppColors.inactive : AppColors.success,
    ),
  ),
  GestionColumn<HistorialEntrada>(
    label: 'Entrada',
    width: 100,
    sortValue: (HistorialEntrada e) => e.fechaEntrada,
    cell: (HistorialEntrada e) => TallerCellText(GestionFormatters.fecha(e.fechaEntrada)),
  ),
  GestionColumn<HistorialEntrada>(
    label: 'Salida',
    width: 100,
    sortValue: (HistorialEntrada e) => e.fechaSalida ?? DateTime(0),
    cell: (HistorialEntrada e) => TallerCellText(GestionFormatters.fecha(e.fechaSalida)),
  ),
  GestionColumn<HistorialEntrada>(
    label: 'Días',
    width: 70,
    alignment: Alignment.centerRight,
    sortValue: (HistorialEntrada e) => e.dias ?? -1,
    cell: (HistorialEntrada e) => TallerCellText(_dias(e)),
  ),
  GestionColumn<HistorialEntrada>(
    label: 'Coste',
    width: 120,
    alignment: Alignment.centerRight,
    sortValue: (HistorialEntrada e) => e.coste,
    cell: (HistorialEntrada e) => TallerCellText(GestionFormatters.moneda(e.coste), bold: true),
  ),
];

/// Resumen de la barra de estado: nº de entradas, coste y desglose por tipo (sin anuladas)
List<String> resumenHistorial(List<HistorialEntrada> todas, List<HistorialEntrada> visibles) {
  final List<HistorialEntrada> validas = visibles
      .where((HistorialEntrada e) => e.situacion == HistorialSituacion.terminada)
      .toList();
  double coste(HistorialTipo? t) => validas
      .where((HistorialEntrada e) => t == null || e.tipo == t)
      .fold<double>(0, (double s, HistorialEntrada e) => s + e.coste);
  return <String>[
    tallerRegistrosLabel(todas.length, visibles.length).replaceAll('registros', 'entradas'),
    'Coste total ${GestionFormatters.moneda(coste(null))}',
    for (final HistorialTipo t in HistorialTipo.values) '${t.displayName} ${GestionFormatters.moneda(coste(t))}',
  ];
}

/// Imprime el historial filtrado
Future<void> imprimirHistorial(List<HistorialEntrada> entradas, {String? subtitle}) {
  return GestionPrint.listado(
    title: 'Historial de Mantenimiento y Reparaciones',
    subtitle: subtitle,
    headers: const <String>[
      'Tipo',
      'Referencia',
      'Vehículo',
      'Taller',
      'Concepto',
      'Estado',
      'Entrada',
      'Salida',
      'Días',
      'Coste',
    ],
    rows: entradas
        .map(
          (HistorialEntrada e) => <String>[
            e.tipo.displayName,
            GestionFormatters.texto(e.referencia),
            GestionFormatters.texto(e.vehiculoMatricula),
            GestionFormatters.texto(e.taller),
            e.concepto,
            e.estadoTexto,
            GestionFormatters.fecha(e.fechaEntrada),
            GestionFormatters.fecha(e.fechaSalida),
            _dias(e),
            GestionFormatters.moneda(e.coste),
          ],
        )
        .toList(),
  );
}
