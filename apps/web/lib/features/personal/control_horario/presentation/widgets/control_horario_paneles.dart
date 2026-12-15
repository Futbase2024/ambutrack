import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/personal/control_horario/domain/jornada_entities.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/control_horario_barras.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/control_horario_contenido.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/detalle/jornada_detail_panel.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/export/control_horario_export.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/hoy/hoy_tab.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/incidencias/incidencias_columns.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/jornadas/jornadas_columns.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/resumen/resumen_cabecera.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/resumen/resumen_columns.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/resumen/resumen_detail_panel.dart';
import 'package:material_ui/material_ui.dart';

/// Filtros, orden y paginación de las rejillas
class ControlHorarioFiltrosEstado {
  const ControlHorarioFiltrosEstado({
    this.query = '',
    this.soloIncidencias = false,
    this.verResueltas = false,
    this.page = 0,
    this.pageSize = 25,
    this.colJornadas = const GestionColumnFilters(),
    this.colResumen = const GestionColumnFilters(),
    this.colIncidencias = const GestionColumnFilters(),
    this.sortJornadas = const GestionSort(columnIndex: 1, ascending: false),
    this.sortResumen = const GestionSort(columnIndex: 0),
    this.sortIncidencias = const GestionSort(columnIndex: 1, ascending: false),
  });

  final String query;
  final bool soloIncidencias;
  final bool verResueltas;
  final int page;
  final int pageSize;
  final GestionColumnFilters colJornadas;
  final GestionColumnFilters colResumen;
  final GestionColumnFilters colIncidencias;
  final GestionSort sortJornadas;
  final GestionSort sortResumen;
  final GestionSort sortIncidencias;

  bool get activo =>
      query.isNotEmpty ||
      soloIncidencias ||
      verResueltas ||
      !colJornadas.isEmpty ||
      !colResumen.isEmpty ||
      !colIncidencias.isEmpty;

  ControlHorarioFiltrosEstado copyWith({
    String? query,
    bool? soloIncidencias,
    bool? verResueltas,
    int? page,
    int? pageSize,
    GestionColumnFilters? colJornadas,
    GestionColumnFilters? colResumen,
    GestionColumnFilters? colIncidencias,
    GestionSort? sortJornadas,
    GestionSort? sortResumen,
    GestionSort? sortIncidencias,
  }) {
    return ControlHorarioFiltrosEstado(
      query: query ?? this.query,
      soloIncidencias: soloIncidencias ?? this.soloIncidencias,
      verResueltas: verResueltas ?? this.verResueltas,
      page: page ?? this.page,
      pageSize: pageSize ?? this.pageSize,
      colJornadas: colJornadas ?? this.colJornadas,
      colResumen: colResumen ?? this.colResumen,
      colIncidencias: colIncidencias ?? this.colIncidencias,
      sortJornadas: sortJornadas ?? this.sortJornadas,
      sortResumen: sortResumen ?? this.sortResumen,
      sortIncidencias: sortIncidencias ?? this.sortIncidencias,
    );
  }
}

/// Datos ya filtrados para la pestaña activa
class ControlHorarioDatosVista {
  const ControlHorarioDatosVista({
    this.jornadasBase = const <JornadaDia>[],
    this.jornadas = const <JornadaDia>[],
    this.resumenesBase = const <ResumenPersona>[],
    this.resumenes = const <ResumenPersona>[],
    this.incidenciasBase = const <IncidenciaFila>[],
    this.incidencias = const <IncidenciaFila>[],
    this.jornada,
    this.persona,
    this.total,
  });

  factory ControlHorarioDatosVista.de(
    ControlHorarioPeriodo? p,
    ControlHorarioTab tab,
    ControlHorarioFiltrosEstado f,
    String? jornadaId,
    String? personaId,
  ) {
    if (p == null) {
      return const ControlHorarioDatosVista();
    }
    final String q = f.query.trim().toLowerCase();
    bool pasa(JornadaDia j) => q.isEmpty || j.personal.nombreCompleto.toLowerCase().contains(q);
    final List<JornadaDia> jBase = p.jornadas
        .where(pasa)
        .where(
          (JornadaDia j) =>
              !f.soloIncidencias || j.incidencias.any((IncidenciaJornada i) => i.tipo != TipoIncidenciaJornada.manual),
        )
        .toList();
    final List<ResumenPersona> rBase = p.resumenes
        .where((ResumenPersona r) => q.isEmpty || r.personal.nombreCompleto.toLowerCase().contains(q))
        .toList();
    final List<IncidenciaFila> iBase = incidenciasDe(p.jornadas.where(pasa).toList(), incluirResueltas: f.verResueltas);
    final List<JornadaDia> js = f.sortJornadas.apply(f.colJornadas.apply(jBase, jornadasColumns), jornadasColumns);
    final List<ResumenPersona> rs = f.sortResumen.apply(f.colResumen.apply(rBase, resumenColumns), resumenColumns);
    final List<IncidenciaFila> ins = f.sortIncidencias.apply(
      f.colIncidencias.apply(iBase, incidenciasColumns),
      incidenciasColumns,
    );

    final JornadaDia? jornada = p.jornadas.where((JornadaDia j) => j.id == jornadaId).firstOrNull;
    final String? idPersona = tab == ControlHorarioTab.resumen ? personaId : (jornada?.personal.id ?? personaId);
    return ControlHorarioDatosVista(
      jornadasBase: jBase,
      jornadas: js,
      resumenesBase: rBase,
      resumenes: rs,
      incidenciasBase: iBase,
      incidencias: ins,
      jornada: jornada,
      persona: p.resumenes.where((ResumenPersona r) => r.personal.id == idPersona).firstOrNull,
      total: switch (tab) {
        ControlHorarioTab.hoy => null,
        ControlHorarioTab.jornadas => js.length,
        ControlHorarioTab.resumen => rs.length,
        ControlHorarioTab.incidencias => ins.length,
      },
    );
  }

  final List<JornadaDia> jornadasBase;
  final List<JornadaDia> jornadas;
  final List<ResumenPersona> resumenesBase;
  final List<ResumenPersona> resumenes;
  final List<IncidenciaFila> incidenciasBase;
  final List<IncidenciaFila> incidencias;
  final JornadaDia? jornada;
  final ResumenPersona? persona;
  final int? total;
}

List<T> _pagina<T>(List<T> rows, ControlHorarioFiltrosEstado f) {
  final int start = (f.page * f.pageSize).clamp(0, rows.length);
  final int end = (start + f.pageSize).clamp(0, rows.length);
  return rows.sublist(start, end);
}

/// Contenido central según la pestaña
class ControlHorarioPestana extends StatelessWidget {
  const ControlHorarioPestana({
    required this.tab,
    required this.periodo,
    required this.datos,
    required this.filtros,
    required this.recargando,
    required this.onFiltros,
    required this.onJornada,
    required this.onPersona,
    super.key,
  });

  final ControlHorarioTab tab;
  final ControlHorarioPeriodo periodo;
  final ControlHorarioDatosVista datos;
  final ControlHorarioFiltrosEstado filtros;
  final bool recargando;
  final ValueChanged<ControlHorarioFiltrosEstado> onFiltros;
  final ValueChanged<JornadaDia> onJornada;
  final ValueChanged<ResumenPersona> onPersona;

  @override
  Widget build(BuildContext context) {
    final ControlHorarioFiltrosEstado f = filtros;
    final int primera = f.page * f.pageSize + 1;
    switch (tab) {
      case ControlHorarioTab.hoy:
        return HoyTab(periodo: periodo, selectedId: datos.jornada?.id, onSelect: onJornada);
      case ControlHorarioTab.jornadas:
        return ControlHorarioRejilla<JornadaDia>(
          columns: jornadasColumns,
          rows: _pagina(datos.jornadas, f),
          filterSource: datos.jornadasBase,
          rowId: (JornadaDia j) => j.id,
          selectedId: datos.jornada?.id,
          onSelect: onJornada,
          sort: f.sortJornadas,
          onSort: (GestionSort s) => onFiltros(f.copyWith(sortJornadas: s)),
          filters: f.colJornadas,
          onFiltersChanged: (GestionColumnFilters c) => onFiltros(f.copyWith(colJornadas: c, page: 0)),
          firstRowNumber: primera,
          emptyMessage: 'No hay jornadas en el periodo',
          recargando: recargando,
        );
      case ControlHorarioTab.resumen:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.all(12),
              child: ResumenCabecera(periodo: periodo),
            ),
            Expanded(
              child: ControlHorarioRejilla<ResumenPersona>(
                columns: resumenColumns,
                rows: _pagina(datos.resumenes, f),
                filterSource: datos.resumenesBase,
                rowId: (ResumenPersona r) => r.personal.id,
                selectedId: datos.persona?.personal.id,
                onSelect: onPersona,
                sort: f.sortResumen,
                onSort: (GestionSort s) => onFiltros(f.copyWith(sortResumen: s)),
                filters: f.colResumen,
                onFiltersChanged: (GestionColumnFilters c) => onFiltros(f.copyWith(colResumen: c, page: 0)),
                firstRowNumber: primera,
                emptyMessage: 'Nadie tiene jornadas en el periodo',
                recargando: recargando,
              ),
            ),
          ],
        );
      case ControlHorarioTab.incidencias:
        return ControlHorarioRejilla<IncidenciaFila>(
          columns: incidenciasColumns,
          rows: _pagina(datos.incidencias, f),
          filterSource: datos.incidenciasBase,
          rowId: (IncidenciaFila i) => i.id,
          selectedId: datos.incidencias
              .where((IncidenciaFila i) => i.jornada.id == datos.jornada?.id)
              .map((IncidenciaFila i) => i.id)
              .firstOrNull,
          onSelect: (IncidenciaFila i) => onJornada(i.jornada),
          sort: f.sortIncidencias,
          onSort: (GestionSort s) => onFiltros(f.copyWith(sortIncidencias: s)),
          filters: f.colIncidencias,
          onFiltersChanged: (GestionColumnFilters c) => onFiltros(f.copyWith(colIncidencias: c, page: 0)),
          firstRowNumber: primera,
          emptyMessage: f.verResueltas ? 'Sin incidencias en el periodo' : 'No hay incidencias pendientes 🎉',
          recargando: recargando,
        );
    }
  }
}

/// Panel lateral según la pestaña
class ControlHorarioPanelDetalle extends StatelessWidget {
  const ControlHorarioPanelDetalle({
    required this.tab,
    required this.periodo,
    required this.datos,
    required this.mes,
    required this.acciones,
    required this.onDia,
    super.key,
  });

  final ControlHorarioTab tab;
  final ControlHorarioPeriodo? periodo;
  final ControlHorarioDatosVista datos;
  final DateTime mes;
  final JornadaAcciones acciones;
  final ValueChanged<JornadaDia> onDia;

  @override
  Widget build(BuildContext context) {
    final ControlHorarioPeriodo? p = periodo;
    if (tab != ControlHorarioTab.resumen || p == null) {
      return JornadaDetailPanel(jornada: datos.jornada, acciones: acciones);
    }
    final ResumenPersona? r = datos.persona;
    return ResumenDetailPanel(
      resumen: r,
      jornadas: r == null ? const <JornadaDia>[] : p.dePersona(r.personal.id),
      mes: mes,
      onDia: onDia,
      onRegistroPdf: () => ControlHorarioExport.registroJornada(periodo: p, personas: <ResumenPersona>[r!]),
    );
  }
}
