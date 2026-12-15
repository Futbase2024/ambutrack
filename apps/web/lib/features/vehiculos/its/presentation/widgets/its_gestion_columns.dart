import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/widgets/its_presentacion.dart';
import 'package:ambutrack_web/features/vehiculos/widgets/gestion/flota_gestion_common.dart';
import 'package:material_ui/material_ui.dart';

/// Acciones de fila de la rejilla de ITS
class ItsFilaAcciones {
  const ItsFilaAcciones({required this.onHistorial, this.onRegistrar});

  final ValueChanged<ItsEstadoVehiculoEntity> onHistorial;

  /// null si el usuario no puede registrar ITS
  final ValueChanged<ItsEstadoVehiculoEntity>? onRegistrar;
}

/// Texto de filtro: el de la celda, sin el marcador de vacío
String _fv(String celda) => celda == GestionFormatters.vacio ? '' : celda;

int _ms(DateTime? d) => d?.millisecondsSinceEpoch ?? 0;

/// Columnas de la rejilla del estado de la ITS de la flota
List<GestionColumn<ItsEstadoVehiculoEntity>> itsGestionColumns(ItsFilaAcciones acciones) {
  return <GestionColumn<ItsEstadoVehiculoEntity>>[
    GestionColumn<ItsEstadoVehiculoEntity>(
      label: 'Matrícula',
      width: 100,
      sortValue: (ItsEstadoVehiculoEntity e) => e.matricula.toLowerCase(),
      filterValue: (ItsEstadoVehiculoEntity e) => e.matricula,
      cell: (ItsEstadoVehiculoEntity e) => FlotaCellText(e.matricula, bold: true),
    ),
    GestionColumn<ItsEstadoVehiculoEntity>(
      label: 'Vehículo',
      flex: 2,
      sortValue: (ItsEstadoVehiculoEntity e) => e.marcaModelo.toLowerCase(),
      filterValue: (ItsEstadoVehiculoEntity e) => e.marcaModelo,
      cell: (ItsEstadoVehiculoEntity e) => FlotaCellText(GestionFormatters.texto(e.marcaModelo)),
    ),
    GestionColumn<ItsEstadoVehiculoEntity>(
      label: 'Estado',
      width: 150,
      sortValue: (ItsEstadoVehiculoEntity e) => e.estado.index,
      filterValue: (ItsEstadoVehiculoEntity e) => e.estado.etiqueta,
      filterKind: GestionFilterKind.lista,
      cell: (ItsEstadoVehiculoEntity e) => ItsEstadoBadge(estado: e.estado),
    ),
    GestionColumn<ItsEstadoVehiculoEntity>(
      label: 'Última inspección',
      width: 120,
      sortValue: (ItsEstadoVehiculoEntity e) => _ms(e.fechaInspeccion),
      filterValue: (ItsEstadoVehiculoEntity e) => _fv(GestionFormatters.fecha(e.fechaInspeccion)),
      cell: (ItsEstadoVehiculoEntity e) => FlotaCellText(GestionFormatters.fecha(e.fechaInspeccion)),
    ),
    GestionColumn<ItsEstadoVehiculoEntity>(
      label: 'Resultado',
      width: 170,
      sortValue: (ItsEstadoVehiculoEntity e) => e.resultado?.index ?? -1,
      filterValue: (ItsEstadoVehiculoEntity e) => e.resultado?.etiqueta ?? '',
      filterKind: GestionFilterKind.lista,
      cell: (ItsEstadoVehiculoEntity e) => e.resultado == null
          ? const FlotaCellText(GestionFormatters.vacio)
          : GestionDotLabel(label: e.resultado!.etiqueta, color: ItsPresentacion.colorResultado(e.resultado)),
    ),
    GestionColumn<ItsEstadoVehiculoEntity>(
      label: 'Entidad',
      flex: 2,
      sortValue: (ItsEstadoVehiculoEntity e) => (e.entidadCertificadora ?? '').toLowerCase(),
      filterValue: (ItsEstadoVehiculoEntity e) => e.entidadCertificadora ?? '',
      cell: (ItsEstadoVehiculoEntity e) => FlotaCellText(GestionFormatters.texto(e.entidadCertificadora)),
    ),
    GestionColumn<ItsEstadoVehiculoEntity>(
      label: 'Nº certificado',
      width: 120,
      sortValue: (ItsEstadoVehiculoEntity e) => (e.numeroCertificado ?? '').toLowerCase(),
      filterValue: (ItsEstadoVehiculoEntity e) => e.numeroCertificado ?? '',
      cell: (ItsEstadoVehiculoEntity e) => FlotaCellText(GestionFormatters.texto(e.numeroCertificado)),
    ),
    GestionColumn<ItsEstadoVehiculoEntity>(
      label: 'Vencimiento',
      width: 110,
      sortValue: (ItsEstadoVehiculoEntity e) => _ms(e.fechaVencimiento),
      filterValue: (ItsEstadoVehiculoEntity e) => _fv(GestionFormatters.fecha(e.fechaVencimiento)),
      cell: (ItsEstadoVehiculoEntity e) => FlotaCellText(GestionFormatters.fecha(e.fechaVencimiento)),
    ),
    GestionColumn<ItsEstadoVehiculoEntity>(
      label: 'Días',
      width: 150,
      sortValue: (ItsEstadoVehiculoEntity e) => e.diasRestantes ?? 1 << 20,
      cell: (ItsEstadoVehiculoEntity e) => FlotaCellText(
        ItsPresentacion.dias(e.diasRestantes),
        color: (e.diasRestantes ?? 1) < 0 ? AppColors.error : null,
      ),
    ),
    GestionColumn<ItsEstadoVehiculoEntity>(
      label: 'Def. pendientes',
      width: 110,
      alignment: Alignment.centerRight,
      sortValue: (ItsEstadoVehiculoEntity e) => e.deficienciasPendientes,
      cell: (ItsEstadoVehiculoEntity e) => FlotaCellText(
        '${e.deficienciasPendientes}',
        bold: e.deficienciasPendientes > 0,
        color: e.deficienciasPendientes > 0 ? AppColors.warning : AppColors.gray400,
      ),
    ),
    GestionColumn<ItsEstadoVehiculoEntity>(
      label: 'Acciones',
      width: 90,
      cell: (ItsEstadoVehiculoEntity e) => _ItsAccionesCelda(item: e, acciones: acciones),
    ),
  ];
}

class _ItsAccionesCelda extends StatelessWidget {
  const _ItsAccionesCelda({required this.item, required this.acciones});

  final ItsEstadoVehiculoEntity item;
  final ItsFilaAcciones acciones;

  @override
  Widget build(BuildContext context) {
    final ValueChanged<ItsEstadoVehiculoEntity>? registrar = acciones.onRegistrar;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        IconButton(
          tooltip: 'Ver historial',
          visualDensity: VisualDensity.compact,
          onPressed: () => acciones.onHistorial(item),
          icon: const Icon(Icons.history, size: 18, color: AppColors.info),
        ),
        if (registrar != null)
          IconButton(
            tooltip: 'Registrar ITS',
            visualDensity: VisualDensity.compact,
            onPressed: () => registrar(item),
            icon: const Icon(Icons.add_circle_outline, size: 18, color: AppColors.primary),
          ),
      ],
    );
  }
}

/// Filtra por texto (matrícula, vehículo, entidad, nº certificado) y estado
List<ItsEstadoVehiculoEntity> filtrarIts(List<ItsEstadoVehiculoEntity> items, {
  required String query,
  required ItsEstado? estado,
}) {
  final String q = query.trim().toLowerCase();
  return items.where((ItsEstadoVehiculoEntity e) {
    final bool coincide = q.isEmpty ||
        e.matricula.toLowerCase().contains(q) ||
        e.marcaModelo.toLowerCase().contains(q) ||
        (e.entidadCertificadora?.toLowerCase().contains(q) ?? false) ||
        (e.numeroCertificado?.toLowerCase().contains(q) ?? false);
    return coincide && (estado == null || e.estado == estado);
  }).toList();
}

/// Nº de vehículos en cada estado
Map<ItsEstado, int> contarIts(List<ItsEstadoVehiculoEntity> items) {
  return <ItsEstado, int>{
    for (final ItsEstado s in ItsEstado.values) s: items.where((ItsEstadoVehiculoEntity e) => e.estado == s).length,
  };
}

/// Resumen para la barra de estado
List<String> resumenIts(List<ItsEstadoVehiculoEntity> todos, int filtrados) {
  final Map<ItsEstado, int> n = contarIts(todos);
  final int bloqueados = todos.where((ItsEstadoVehiculoEntity e) => e.estado.bloqueaAsignacion).length;
  return <String>[
    flotaResumenRegistros(todos.length, filtrados),
    for (final ItsEstado s in ItsEstado.values) '${s.etiqueta} ${n[s]}',
    'No asignables $bloqueados',
  ];
}

/// Imprime el listado (filtrado y ordenado)
Future<void> imprimirIts(List<ItsEstadoVehiculoEntity> items) {
  return GestionPrint.listado(
    title: 'ITS (Inspección Técnico-Sanitaria)',
    headers: const <String>[
      'Matrícula', 'Vehículo', 'Estado', 'Última', 'Resultado', 'Entidad', 'Vencimiento', 'Días', 'Def. pend.',
    ],
    rows: items
        .map(
          (ItsEstadoVehiculoEntity e) => <String>[
            e.matricula,
            GestionFormatters.texto(e.marcaModelo),
            e.estado.etiqueta,
            GestionFormatters.fecha(e.fechaInspeccion),
            e.resultado?.etiqueta ?? GestionFormatters.vacio,
            GestionFormatters.texto(e.entidadCertificadora),
            GestionFormatters.fecha(e.fechaVencimiento),
            ItsPresentacion.dias(e.diasRestantes),
            '${e.deficienciasPendientes}',
          ],
        )
        .toList(),
  );
}
