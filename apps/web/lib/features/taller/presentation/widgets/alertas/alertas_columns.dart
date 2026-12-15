import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/alertas/alerta_presentacion.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/consulta/taller_consulta_common.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/gestion/taller_gestion_columns.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/gestion/taller_gestion_common.dart';
import 'package:material_ui/material_ui.dart';

/// Valor del filtro de estado: todas las no resueltas (por defecto)
const String alertaFiltroAbiertas = '';

/// Valor del filtro de estado: todas, incluidas las resueltas recientes
const String alertaFiltroTodas = 'todas';

/// Opciones del filtro de tipo
final Map<String, String> alertaTipoOptions = <String, String>{
  tallerFiltroTodos: 'Todos',
  for (final TipoAlertaMantenimiento t in TipoAlertaMantenimiento.values) t.value: t.displayName,
};

/// Opciones del filtro de severidad
final Map<String, String> alertaSeveridadOptions = <String, String>{
  tallerFiltroTodos: 'Todas',
  for (final SeveridadAlertaMantenimiento s in SeveridadAlertaMantenimiento.values) s.value: s.displayName,
};

/// Opciones del filtro de estado
final Map<String, String> alertaEstadoOptions = <String, String>{
  alertaFiltroAbiertas: 'Sin resolver',
  for (final EstadoAlertaMantenimiento e in EstadoAlertaMantenimiento.values) e.value: e.displayName,
  alertaFiltroTodas: 'Todas (con histórico)',
};

/// Criterios de filtrado de alertas
class AlertasFiltro {
  const AlertasFiltro({
    this.query = '',
    this.tipo = tallerFiltroTodos,
    this.severidad = tallerFiltroTodos,
    this.estado = alertaFiltroAbiertas,
  });

  final String query;
  final String tipo;
  final String severidad;
  final String estado;

  bool get activo => query.isNotEmpty || tipo.isNotEmpty || severidad.isNotEmpty || estado != alertaFiltroAbiertas;

  AlertasFiltro copyWith({String? query, String? tipo, String? severidad, String? estado}) => AlertasFiltro(
    query: query ?? this.query,
    tipo: tipo ?? this.tipo,
    severidad: severidad ?? this.severidad,
    estado: estado ?? this.estado,
  );

  bool _estadoCoincide(AlertaMantenimientoEntity a) {
    if (estado == alertaFiltroTodas) {
      return true;
    }
    return estado == alertaFiltroAbiertas ? a.abierta : a.estado.value == estado;
  }

  bool matches(AlertaMantenimientoEntity a) {
    final String q = query.trim().toLowerCase();
    final bool texto =
        q.isEmpty ||
        a.detalle.toLowerCase().contains(q) ||
        (a.vehiculoMatricula?.toLowerCase().contains(q) ?? false) ||
        (a.nota?.toLowerCase().contains(q) ?? false);
    return texto &&
        _estadoCoincide(a) &&
        (tipo.isEmpty || a.tipo.value == tipo) &&
        (severidad.isEmpty || a.severidad.value == severidad);
  }
}

/// Columnas de la rejilla de alertas
final List<GestionColumn<AlertaMantenimientoEntity>> alertasColumns = <GestionColumn<AlertaMantenimientoEntity>>[
  GestionColumn<AlertaMantenimientoEntity>(
    label: 'Severidad',
    width: 115,
    sortValue: (AlertaMantenimientoEntity a) => a.severidad.index,
    filterValue: (AlertaMantenimientoEntity a) => a.severidad.displayName,
    cell: (AlertaMantenimientoEntity a) =>
        GestionDotLabel(label: a.severidad.displayName, color: severidadAlertaColor(a.severidad)),
  ),
  GestionColumn<AlertaMantenimientoEntity>(
    label: 'Estado',
    width: 110,
    sortValue: (AlertaMantenimientoEntity a) => a.estado.index,
    filterValue: (AlertaMantenimientoEntity a) => a.estado.displayName,
    cell: (AlertaMantenimientoEntity a) =>
        GestionDotLabel(label: a.estado.displayName, color: estadoAlertaColor(a.estado)),
  ),
  GestionColumn<AlertaMantenimientoEntity>(
    label: 'Tipo',
    flex: 2,
    sortValue: (AlertaMantenimientoEntity a) => a.tipo.displayName,
    filterValue: (AlertaMantenimientoEntity a) => a.tipo.displayName,
    cell: (AlertaMantenimientoEntity a) => TallerCellText(a.tipo.displayName),
  ),
  GestionColumn<AlertaMantenimientoEntity>(
    label: 'Vehículo',
    flex: 2,
    sortValue: (AlertaMantenimientoEntity a) => (a.vehiculoMatricula ?? '').toLowerCase(),
    filterValue: (AlertaMantenimientoEntity a) => a.vehiculoMatricula ?? '',
    cell: (AlertaMantenimientoEntity a) => TallerCellText(GestionFormatters.texto(a.vehiculoMatricula), bold: true),
  ),
  GestionColumn<AlertaMantenimientoEntity>(
    label: 'Detalle',
    flex: 6,
    sortValue: (AlertaMantenimientoEntity a) => a.detalle.toLowerCase(),
    cell: (AlertaMantenimientoEntity a) => Text(a.detalle, maxLines: 1, overflow: TextOverflow.ellipsis),
  ),
  GestionColumn<AlertaMantenimientoEntity>(
    label: 'Fecha límite',
    width: 105,
    sortValue: (AlertaMantenimientoEntity a) => a.fechaLimite ?? DateTime(9999),
    cell: (AlertaMantenimientoEntity a) => TallerCellText(GestionFormatters.fecha(a.fechaLimite)),
  ),
  GestionColumn<AlertaMantenimientoEntity>(
    label: 'Días',
    width: 130,
    alignment: Alignment.centerRight,
    sortValue: (AlertaMantenimientoEntity a) => a.urgencia,
    cell: (AlertaMantenimientoEntity a) => Text(
      a.diasTexto,
      style: TextStyle(
        fontWeight: FontWeight.w600,
        color: a.severidad == SeveridadAlertaMantenimiento.critica && a.abierta ? AppColors.error : null,
      ),
    ),
  ),
];

/// Resumen de la barra de estado (cuenta solo las alertas sin resolver)
List<String> resumenAlertas(List<AlertaMantenimientoEntity> todas, List<AlertaMantenimientoEntity> visibles) {
  final List<AlertaMantenimientoEntity> abiertas = visibles.where((AlertaMantenimientoEntity a) => a.abierta).toList();
  int contar(SeveridadAlertaMantenimiento s) =>
      abiertas.where((AlertaMantenimientoEntity a) => a.severidad == s).length;
  final int pendientes = abiertas
      .where((AlertaMantenimientoEntity a) => a.estado == EstadoAlertaMantenimiento.activa)
      .length;
  return <String>[
    tallerRegistrosLabel(todas.length, visibles.length).replaceAll('registros', 'alertas'),
    '$pendientes pendientes',
    '${contar(SeveridadAlertaMantenimiento.critica)} críticas',
    '${contar(SeveridadAlertaMantenimiento.aviso)} avisos',
    '${contar(SeveridadAlertaMantenimiento.info)} informativas',
  ];
}

/// Imprime el listado de alertas filtrado
Future<void> imprimirAlertas(List<AlertaMantenimientoEntity> alertas) {
  return GestionPrint.listado(
    title: 'Alertas de Mantenimiento',
    headers: const <String>['Severidad', 'Estado', 'Tipo', 'Vehículo', 'Detalle', 'Fecha límite', 'Días'],
    rows: alertas
        .map(
          (AlertaMantenimientoEntity a) => <String>[
            a.severidad.displayName,
            a.estado.displayName,
            a.tipo.displayName,
            GestionFormatters.texto(a.vehiculoMatricula),
            a.detalle,
            GestionFormatters.fecha(a.fechaLimite),
            a.diasTexto,
          ],
        )
        .toList(),
  );
}
