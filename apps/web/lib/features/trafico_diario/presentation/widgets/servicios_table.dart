import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/context_menu/custom_context_menu.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/servicios/servicios/domain/entities/servicio_entity.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificacion_analisis.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificar_acciones.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificar_filtros.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_kpi_bar.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_row_actions.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_traslado_valores.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_traslados_bar.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_traslados_columns.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/traslado_row_builder.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Traslados que se arrastran desde la rejilla (o el cronograma) a un recurso
class TrasladosArrastrados {
  const TrasladosArrastrados(this.ids);

  final List<String> ids;
}

/// Rejilla de traslados del día en "Planificar Servicios".
///
/// - Pestañas de estado y avisos (urgentes, conflictos) en una sola barra que filtran al pulsarlos
/// - `GestionGrid`: columnas a medida de cada usuario, filtros estilo Excel…
/// - Hora en naranja/rojo si queda poco y no hay conductor; ⚠ si hay conflictos
/// - Botones rápidos al pasar el ratón y menú contextual (clic derecho)
/// - Teclas: A asignar · D desasignar · H hora · Supr cancelar · Espacio marcar
/// - Las filas se arrastran al panel de recursos para asignarlas
class ServiciosTable extends StatefulWidget {
  const ServiciosTable({
    required this.traslados,
    required this.trasladosSeleccionados,
    required this.serviciosPorTraslado,
    required this.localidadesPorId,
    required this.personalPorId,
    required this.localidadesPorNombreHospital,
    required this.onSelectionChanged,
    required this.acciones,
    required this.analisis,
    required this.filtros,
    required this.onFiltros,
    this.onEditarServicio,
    this.barraInicio,
    this.barraFin,
    super.key,
  });

  final List<TrasladoEntity> traslados;
  final Set<String> trasladosSeleccionados;
  final Map<String, ServicioEntity> serviciosPorTraslado;
  final Map<String, String> localidadesPorId;
  final Map<String, String> personalPorId;
  final Map<String, String> localidadesPorNombreHospital;
  final ValueChanged<Set<String>> onSelectionChanged;
  final PlanificarAcciones acciones;
  final PlanificacionAnalisis analisis;
  final void Function(ServicioEntity servicio)? onEditarServicio;

  /// Filtros compartidos con el mapa (viven en la página)
  final PlanificarFiltros filtros;
  final ValueChanged<PlanificarFiltros> onFiltros;

  /// Inicio y final de la barra única (día y acciones de la página)
  final Widget? barraInicio;
  final Widget? barraFin;

  @override
  State<ServiciosTable> createState() => _ServiciosTableState();
}

class _ServiciosTableState extends State<ServiciosTable> {
  GestionSort _sort = const GestionSort(columnIndex: 1);
  String? _selectedId;

  PlanificarAcciones get _acc => widget.acciones;

  TrasladoRowBuilder _menuBuilder() {
    TrasladoEntity? porId(String id) => widget.traslados.where((TrasladoEntity t) => t.id == id).firstOrNull;
    return TrasladoRowBuilder(
      serviciosPorTraslado: widget.serviciosPorTraslado,
      localidadesPorId: widget.localidadesPorId,
      personalPorId: widget.personalPorId,
      localidadesPorNombreHospital: widget.localidadesPorNombreHospital,
      trasladosSeleccionados: widget.trasladosSeleccionados,
      context: context,
      onDesasignarConductor: (String id) => _acc.desasignar(<String>[id]),
      onDesasignarConductorMasivoRequested: () => _acc.desasignar(widget.trasladosSeleccionados.toList()),
      onEditarServicio: widget.onEditarServicio,
      onAsignarConductorRequested: (String id, String _) => _acc.asignarConDialogo(<String>[id]),
      onAsignarConductorMasivoRequested: () => _acc.asignarConDialogo(widget.trasladosSeleccionados.toList()),
      onModificarHora: (String id, DateTime? _, String _) => _withTraslado(porId(id), _acc.modificarHora),
      onCancelarTraslado: (String id, String _, DateTime? _, String _, String _) =>
          _withTraslado(porId(id), _acc.cancelar),
      onVerHistorial: (String id, String _) => _withTraslado(porId(id), _acc.historial),
      onReactivarTraslado: _acc.reactivar,
    );
  }

  void _withTraslado(TrasladoEntity? t, Future<void> Function(TrasladoEntity) action) {
    if (t != null) {
      action(t);
    }
  }

  /// Menú contextual: el de siempre + "Asignar ida y vuelta"
  List<ContextMenuOption> _menu(TrasladoRowBuilder builder, TrasladoEntity t) {
    final TrasladoEntity? pareja = widget.analisis.pareja[t.id];
    final bool sinConductor = t.idConductor == null && GrupoPlanificacion.of(t) == GrupoPlanificacion.sinAsignar;
    return <ContextMenuOption>[
      ...builder.contextMenuOptions(t),
      if (sinConductor && pareja != null && pareja.idConductor == null)
        ContextMenuOption(
          label: 'Asignar ida y vuelta',
          emoji: '🔗',
          onTap: () => _acc.asignarConDialogo(<String>[t.id, pareja.id]),
        ),
    ];
  }

  /// Teclas sobre la fila seleccionada
  bool _onRowKey(LogicalKeyboardKey key, TrasladoEntity t) {
    final bool abierto = !<GrupoPlanificacion>{
      GrupoPlanificacion.finalizados,
      GrupoPlanificacion.cancelados,
    }.contains(GrupoPlanificacion.of(t));
    if (key == LogicalKeyboardKey.keyA && abierto) {
      _acc.asignarConDialogo(_acc.idsDe(t));
    } else if (key == LogicalKeyboardKey.keyD && abierto && t.idConductor != null) {
      _acc.desasignar(_acc.idsDe(t));
    } else if (key == LogicalKeyboardKey.keyH && abierto) {
      _acc.modificarHora(t);
    } else if (key == LogicalKeyboardKey.keyR && PlanificarAcciones.esReactivable(t)) {
      _acc.reactivar(t);
    } else if ((key == LogicalKeyboardKey.delete || key == LogicalKeyboardKey.backspace) && t.estado == 'pendiente') {
      _acc.cancelar(t);
    } else {
      return false;
    }
    return true;
  }

  Color? _accent(TrasladoEntity t) => switch (widget.analisis.urgencia(t)) {
    UrgenciaTraslado.critica => AppColors.error,
    UrgenciaTraslado.proxima => AppColors.warning,
    UrgenciaTraslado.ninguna => widget.analisis.conflictos.containsKey(t.id) ? AppColors.warning : null,
  };

  /// Fondo de toda la fila según su situación (suave, para leer muchas filas)
  Color? _tint(TrasladoEntity t) {
    final UrgenciaTraslado urgencia = widget.analisis.urgencia(t);
    if (urgencia == UrgenciaTraslado.critica) {
      return AppColors.emergency.withValues(alpha: 0.12);
    }
    if (urgencia == UrgenciaTraslado.proxima) {
      return AppColors.warning.withValues(alpha: 0.12);
    }
    return switch (GrupoPlanificacion.of(t)) {
      GrupoPlanificacion.sinAsignar => null,
      GrupoPlanificacion.asignados => AppColors.success.withValues(alpha: 0.07),
      GrupoPlanificacion.enCurso => AppColors.info.withValues(alpha: 0.10),
      GrupoPlanificacion.finalizados => AppColors.gray400.withValues(alpha: 0.12),
      GrupoPlanificacion.cancelados => AppColors.gray400.withValues(alpha: 0.22),
    };
  }

  Object? _dragData(TrasladoEntity t) {
    final GrupoPlanificacion g = GrupoPlanificacion.of(t);
    if (g == GrupoPlanificacion.finalizados || g == GrupoPlanificacion.cancelados) {
      return null;
    }
    return TrasladosArrastrados(_acc.idsDe(t));
  }

  String _dragLabel(TrasladoEntity t) {
    final int n = _acc.idsDe(t).length;
    return n > 1 ? '$n traslados' : '${horaDe(t)} ${_acc.paciente(t)}'.trim();
  }

  static String horaDe(TrasladoEntity t) {
    final DateTime? h = t.horaProgramada?.toLocal();
    return h == null ? '' : '${h.hour.toString().padLeft(2, '0')}:${h.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final TrasladoRowBuilder builder = _menuBuilder();
    final List<GestionColumn<TrasladoEntity>> columns = planificarTrasladosColumns(
      valores: PlanificarTrasladoValores(
        serviciosPorTraslado: widget.serviciosPorTraslado,
        localidadesPorId: widget.localidadesPorId,
        personalPorId: widget.personalPorId,
        localidadesPorNombreHospital: widget.localidadesPorNombreHospital,
      ),
      analisis: widget.analisis,
      menu: (TrasladoEntity t) => _menu(builder, t),
    );
    final PlanificarFiltros filtros = widget.filtros;
    final List<TrasladoEntity> base = filtros.base(widget.traslados, widget.analisis);
    final List<TrasladoEntity> visibles = _sort.apply(filtros.columnas.apply(base, columns), columns);
    void onFilters(GestionColumnFilters f) => widget.onFiltros(filtros.conColumnas(f));

    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.gray200),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            PlanificarTrasladosBar(
              analisis: widget.analisis,
              rapido: filtros.rapido,
              onRapidoChanged: (FiltroRapidoPlanificacion? f) => widget.onFiltros(filtros.conRapido(f)),
              seleccionados: widget.trasladosSeleccionados.length,
              columns: columns,
              filters: filtros.columnas,
              onFiltersChanged: onFilters,
              onLimpiarSeleccion: () => widget.onSelectionChanged(<String>{}),
              onAsignar: () => _acc.asignarConDialogo(widget.trasladosSeleccionados.toList()),
              onDesasignar: () => _acc.desasignar(widget.trasladosSeleccionados.toList()),
              inicio: widget.barraInicio,
              fin: widget.barraFin,
            ),
            Expanded(
              child: GestionGrid<TrasladoEntity>(
                // Clave fija: las preferencias del usuario no dependen de los títulos
                layoutKey: 'planificar_servicios',
                columns: columns,
                rows: visibles,
                rowId: (TrasladoEntity t) => t.id,
                selectedId: _selectedId,
                onSelect: (TrasladoEntity t) => setState(() => _selectedId = t.id),
                onActivate: builder.mostrarDetalles,
                sort: _sort,
                onSort: (GestionSort s) => setState(() => _sort = s),
                filters: filtros.columnas,
                onFiltersChanged: onFilters,
                filterSource: base,
                checkedIds: widget.trasladosSeleccionados,
                onCheckedChanged: widget.onSelectionChanged,
                rowAccent: _accent,
                rowTint: _tint,
                // Pantalla de tráfico: el máximo de filas a la vista
                defaultDensity: GestionGridDensity.trafico,
                showRowNumbers: false,
                filterRowByDefault: false,
                rowActions: (TrasladoEntity t) => PlanificarRowActions(
                  traslado: t,
                  acciones: _acc,
                  analisis: widget.analisis,
                  onDetalle: () => builder.mostrarDetalles(t),
                ),
                rowDragData: _dragData,
                rowDragLabel: _dragLabel,
                onRowKey: _onRowKey,
                emptyMessage: widget.traslados.isEmpty
                    ? 'No hay traslados para el día seleccionado'
                    : 'Ningún traslado coincide con los filtros',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
