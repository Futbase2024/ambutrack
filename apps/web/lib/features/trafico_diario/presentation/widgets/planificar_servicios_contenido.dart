import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/servicios/servicios/domain/entities/servicio_entity.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificacion_analisis.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificar_acciones.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificar_datos_auxiliares.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificar_vista_prefs.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recurso_turno.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/incidencias/incidencias_pendientes_banner.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/jornada_conductor/jornada_conductor_dialog.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_cronograma.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_mapa.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_panel_inferior.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_row_actions.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/recursos_panel.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/recursos_panel_inferior.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/servicios_table.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/traslado_row_builder.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/traslados_14_days_view.dart';
import 'package:material_ui/material_ui.dart';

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

  @override
  Widget build(BuildContext context) {
    final AccionDeshacer? ultima = deshacer;
    final Widget vista = mapa ? _Mapa(c: this) : (cronograma ? _Cronograma(c: this) : _Tabla(c: this));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const IncidenciasPendientesBanner(),
        if (!_tabla) ...<Widget>[
          _BarraSuelta(inicio: barraInicio, fin: barraFin),
          const SizedBox(height: 4),
        ],
        if (show14DaysView) ...<Widget>[
          Traslados14DaysView(traslados: traslados, selectedDay: selectedDay, onDaySelected: onDaySelected),
          const SizedBox(height: 8),
        ],
        Expanded(child: _ConPanel(c: this, vista: vista)),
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
            _PanelOcultoBarra(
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
    return PlanificarMapa(
      traslados: c.traslados,
      analisis: c.analisis,
      valores: c.acciones.valores,
      onDetalle: c._detalle(context).mostrarDetalles,
    );
  }
}

/// Barra con el día y las acciones en cronograma y mapa (la tabla la lleva dentro)
class _BarraSuelta extends StatelessWidget {
  const _BarraSuelta({required this.inicio, required this.fin});

  final Widget inicio;
  final Widget fin;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.gray200),
      ),
      child: Row(children: <Widget>[inicio, const Spacer(), fin]),
    );
  }
}

/// Franja fina bajo la tabla para volver a mostrar los conductores de turno
class _PanelOcultoBarra extends StatelessWidget {
  const _PanelOcultoBarra({required this.total, required this.onAbrir});

  final int total;
  final VoidCallback onAbrir;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primarySurface,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        onTap: onAbrir,
        borderRadius: BorderRadius.circular(6),
        child: SizedBox(
          height: 26,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              const Icon(Icons.keyboard_double_arrow_up, size: 16, color: AppColors.primary),
              const SizedBox(width: 6),
              Text(
                'MOSTRAR CONDUCTORES DE TURNO ($total)',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.3,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
