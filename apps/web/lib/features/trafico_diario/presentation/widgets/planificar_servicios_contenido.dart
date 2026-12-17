import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/servicios/servicios/domain/entities/servicio_entity.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificacion_analisis.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificar_acciones.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificar_datos_auxiliares.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificar_filtros.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificar_vista_prefs.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recurso_turno.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/incidencias/incidencias_pendientes_banner.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/jornada_conductor/jornada_conductor_dialog.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_contenido_barras.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_cronograma.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_mapa.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_mapa_controles.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_panel_inferior.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_row_actions.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/recursos_panel.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/recursos_panel_inferior.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/servicios_table.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/traslado_row_builder.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/traslados_14_days_view.dart';
import 'package:flutter/material.dart';

/// Cuerpo de la planificación:
///
/// ```
/// ┌───────────── vista 14 días (opcional) ─────────────┐
/// │ tabla (con su barra), cronograma o mapa │ panel de │   panel de conductores:
/// │                                         │ conduct. │   derecha, abajo u oculto
/// ├──── aviso "Deshacer" de la última asignación ──────┤
/// ```
class PlanificarServiciosContenido extends StatelessWidget {
  const PlanificarServiciosContenido({
    required this.traslados,
    required this.selectedDay,
    required this.ahora,
    required this.show14DaysView,
    required this.cronograma,
    required this.mapa,
    required this.mapaAmpliado,
    required this.onMapaAmpliado,
    required this.onMapaVentana,
    required this.posicionPanel,
    required this.alturaPanel,
    required this.recursos,
    required this.cargandoRecursos,
    required this.seleccionados,
    required this.serviciosPorTraslado,
    required this.aux,
    required this.analisis,
    required this.acciones,
    required this.deshacer,
    required this.filtros,
    required this.onFiltros,
    required this.barraInicio,
    required this.barraFin,
    required this.onCerrarDeshacer,
    required this.onSelectionChanged,
    required this.onDaySelected,
    required this.onRecargarRecursos,
    required this.onPosicionPanel,
    required this.onAlturaPanel,
    required this.onEditarServicio,
    super.key,
  });

  final List<TrasladoEntity> traslados;
  final DateTime selectedDay;
  final DateTime ahora;
  final bool show14DaysView;
  final bool cronograma;

  /// Vista mapa (tiene prioridad sobre tabla y cronograma)
  final bool mapa;

  /// Mapa a toda la página: sin panel de conductores ni vista de 14 días
  final bool mapaAmpliado;
  final VoidCallback onMapaAmpliado;

  /// Abre el mapa en otra ventana del navegador
  final VoidCallback onMapaVentana;
  final PosicionPanelRecursos posicionPanel;

  /// Altura del panel de conductores cuando va abajo
  final double alturaPanel;
  final List<RecursoTurno> recursos;
  final bool cargandoRecursos;
  final Set<String> seleccionados;
  final Map<String, ServicioEntity> serviciosPorTraslado;
  final PlanificarDatosAuxiliares aux;
  final PlanificacionAnalisis analisis;
  final PlanificarAcciones acciones;
  final AccionDeshacer? deshacer;

  /// Pestaña de estado y filtros de columna (Ida/Vuelta…): los mismos en tabla y mapa
  final PlanificarFiltros filtros;
  final ValueChanged<PlanificarFiltros> onFiltros;

  /// Día y acciones de la pantalla: dentro de la barra de la tabla, o en una
  /// barra propia en cronograma y mapa
  final Widget barraInicio;
  final Widget barraFin;
  final VoidCallback onCerrarDeshacer;
  final ValueChanged<Set<String>> onSelectionChanged;
  final ValueChanged<DateTime> onDaySelected;
  final VoidCallback onRecargarRecursos;
  final ValueChanged<PosicionPanelRecursos> onPosicionPanel;
  final ValueChanged<double> onAlturaPanel;
  final ValueChanged<ServicioEntity> onEditarServicio;

  bool get _tabla => !mapa && !cronograma;

  bool get _ampliado => mapa && mapaAmpliado;

  @override
  Widget build(BuildContext context) {
    final AccionDeshacer? ultima = deshacer;
    final Widget vista = mapa ? _Mapa(c: this) : (cronograma ? _Cronograma(c: this) : _Tabla(c: this));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const IncidenciasPendientesBanner(),
        if (!_tabla) ...<Widget>[
          PlanificarBarraSuelta(
            inicio: barraInicio,
            fin: barraFin,
            tipo: mapa
                ? PlanificarTipoMapa(
                    filtros: filtros,
                    onFiltros: onFiltros,
                    columns: columnasFiltroPlanificacion(acciones.valores, analisis),
                  )
                : null,
          ),
          const SizedBox(height: 4),
        ],
        if (show14DaysView && !_ampliado) ...<Widget>[
          Traslados14DaysView(traslados: traslados, selectedDay: selectedDay, onDaySelected: onDaySelected),
          const SizedBox(height: 8),
        ],
        Expanded(child: _ampliado ? vista : _ConPanel(c: this, vista: vista)),
        if (ultima != null) ...<Widget>[
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: PlanificarDeshacerBanner(accion: ultima, onCerrar: onCerrarDeshacer),
          ),
        ],
      ],
    );
  }
}

extension on PlanificarServiciosContenido {
  /// Abre el detalle de la jornada del conductor `r`
  void _abrirJornada(BuildContext context, RecursoTurno r) {
    JornadaConductorDialog.show(
      context: context,
      recurso: r,
      recursos: recursos,
      dia: selectedDay,
      ahora: ahora,
      acciones: acciones,
      onDetalle: _detalle(context).mostrarDetalles,
    );
  }

  /// Abre el detalle de un traslado (diálogo)
  TrasladoRowBuilder _detalle(BuildContext context) => TrasladoRowBuilder(
    serviciosPorTraslado: serviciosPorTraslado,
    localidadesPorId: aux.localidadesPorId,
    personalPorId: aux.personalPorId,
    localidadesPorNombreHospital: aux.localidadesPorNombreHospital,
    trasladosSeleccionados: seleccionados,
    context: context,
    onEditarServicio: onEditarServicio,
  );
}

/// La vista con el panel de conductores donde el usuario lo quiera
class _ConPanel extends StatelessWidget {
  const _ConPanel({required this.c, required this.vista});

  final PlanificarServiciosContenido c;
  final Widget vista;

  @override
  Widget build(BuildContext context) {
    switch (c.posicionPanel) {
      case PosicionPanelRecursos.oculto:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Expanded(child: vista),
            const SizedBox(height: 4),
            PlanificarPanelOcultoBarra(
              total: c.recursos.length,
              onAbrir: () => c.onPosicionPanel(PosicionPanelRecursos.abajo),
            ),
          ],
        );
      case PosicionPanelRecursos.abajo:
        return PlanificarPanelInferior(
          arriba: vista,
          altura: c.alturaPanel,
          onAltura: c.onAlturaPanel,
          abajo: RecursosPanelInferior(
            recursos: c.recursos,
            traslados: c.traslados,
            ahora: c.ahora,
            cargando: c.cargandoRecursos,
            paciente: c.acciones.paciente,
            recorrido: c.acciones.valores.recorrido,
            onAsignar: (List<String> ids, RecursoTurno r) => c.acciones.asignar(ids, r.conductorConVehiculo),
            onAbrirJornada: (RecursoTurno r) => c._abrirJornada(context, r),
            onDetalle: c._detalle(context).mostrarDetalles,
            onRecargar: c.onRecargarRecursos,
          ),
        );
      case PosicionPanelRecursos.derecha:
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Expanded(child: vista),
            const SizedBox(width: 8),
            SizedBox(
              width: 280,
              child: RecursosPanel(
                recursos: c.recursos,
                traslados: c.traslados,
                analisis: c.analisis,
                ahora: c.ahora,
                cargando: c.cargandoRecursos,
                onAsignar: (List<String> ids, RecursoTurno r) => c.acciones.asignar(ids, r.conductorConVehiculo),
                onAbrirJornada: (RecursoTurno r) => c._abrirJornada(context, r),
                onRecargar: c.onRecargarRecursos,
                onCerrar: () => c.onPosicionPanel(PosicionPanelRecursos.oculto),
              ),
            ),
          ],
        );
    }
  }
}

/// Vista de tabla (lleva el día y las acciones dentro de su barra)
class _Tabla extends StatelessWidget {
  const _Tabla({required this.c});

  final PlanificarServiciosContenido c;

  @override
  Widget build(BuildContext context) {
    return ServiciosTable(
      traslados: c.traslados,
      trasladosSeleccionados: c.seleccionados,
      serviciosPorTraslado: c.serviciosPorTraslado,
      localidadesPorId: c.aux.localidadesPorId,
      personalPorId: c.aux.personalPorId,
      localidadesPorNombreHospital: c.aux.localidadesPorNombreHospital,
      onSelectionChanged: c.onSelectionChanged,
      acciones: c.acciones,
      analisis: c.analisis,
      onEditarServicio: c.onEditarServicio,
      filtros: c.filtros,
      onFiltros: c.onFiltros,
      barraInicio: c.barraInicio,
      barraFin: c.barraFin,
    );
  }
}

/// Vista de cronograma
class _Cronograma extends StatelessWidget {
  const _Cronograma({required this.c});

  final PlanificarServiciosContenido c;

  @override
  Widget build(BuildContext context) {
    return PlanificarCronograma(
      traslados: c.traslados,
      recursos: c.recursos,
      analisis: c.analisis,
      paciente: c.acciones.paciente,
      ahora: c.ahora,
      onAsignar: (List<String> ids, RecursoTurno r) => c.acciones.asignar(ids, r.conductorConVehiculo),
      onDesasignar: c.acciones.desasignar,
      onDetalle: c._detalle(context).mostrarDetalles,
    );
  }
}

/// Vista de mapa
class _Mapa extends StatelessWidget {
  const _Mapa({required this.c});

  final PlanificarServiciosContenido c;

  @override
  Widget build(BuildContext context) {
    final List<GestionColumn<TrasladoEntity>> columns = columnasFiltroPlanificacion(c.acciones.valores, c.analisis);
    // Lo mismo que se ve en la tabla: pestaña de estado, Ida/Vuelta y filtros de columna;
    // si hay marcados en la tabla, solo esos
    final List<TrasladoEntity> visibles = c.filtros.aplicar(c.traslados, columns, c.analisis);
    final bool soloMarcados = c.seleccionados.isNotEmpty;
    return PlanificarMapa(
      traslados: soloMarcados ? visibles.where((TrasladoEntity t) => c.seleccionados.contains(t.id)).toList() : visibles,
      soloMarcados: soloMarcados,
      analisis: c.analisis,
      valores: c.acciones.valores,
      coordenadasCentros: c.aux.coordenadasCentros,
      onDetalle: c._detalle(context).mostrarDetalles,
      recursos: c.recursos,
      dia: c.selectedDay,
      onAsignar: (List<String> ids, RecursoTurno r) => c.acciones.asignar(ids, r.conductorConVehiculo),
      controles: ControlesVistaMapa(
        ampliado: c.mapaAmpliado,
        onAmpliar: c.onMapaAmpliado,
        onVentana: c.onMapaVentana,
      ),
    );
  }
}
