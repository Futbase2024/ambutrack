import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/servicios/servicios/domain/entities/servicio_entity.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificacion_analisis.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificar_acciones.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificar_datos_auxiliares.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recurso_turno.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/incidencias/incidencias_pendientes_banner.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/jornada_conductor/jornada_conductor_dialog.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_cronograma.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_mapa.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_row_actions.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/recursos_panel.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/servicios_table.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/traslado_row_builder.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/traslados_14_days_view.dart';
import 'package:flutter/material.dart';

/// Cuerpo de la planificación:
///
/// ```
/// ┌───────────── vista 14 días (opcional) ─────────────┐
/// │ tabla, cronograma o mapa         │ conductores de  │
/// │                                   │ turno (panel)   │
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
    required this.recursosVisibles,
    required this.recursos,
    required this.cargandoRecursos,
    required this.seleccionados,
    required this.serviciosPorTraslado,
    required this.aux,
    required this.analisis,
    required this.acciones,
    required this.deshacer,
    required this.onCerrarDeshacer,
    required this.onSelectionChanged,
    required this.onDaySelected,
    required this.onRecargarRecursos,
    required this.onToggleRecursos,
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
  final bool recursosVisibles;
  final List<RecursoTurno> recursos;
  final bool cargandoRecursos;
  final Set<String> seleccionados;
  final Map<String, ServicioEntity> serviciosPorTraslado;
  final PlanificarDatosAuxiliares aux;
  final PlanificacionAnalisis analisis;
  final PlanificarAcciones acciones;
  final AccionDeshacer? deshacer;
  final VoidCallback onCerrarDeshacer;
  final ValueChanged<Set<String>> onSelectionChanged;
  final ValueChanged<DateTime> onDaySelected;
  final VoidCallback onRecargarRecursos;
  final VoidCallback onToggleRecursos;
  final ValueChanged<ServicioEntity> onEditarServicio;

  @override
  Widget build(BuildContext context) {
    final AccionDeshacer? ultima = deshacer;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const IncidenciasPendientesBanner(),
        if (show14DaysView) ...<Widget>[
          Traslados14DaysView(traslados: traslados, selectedDay: selectedDay, onDaySelected: onDaySelected),
          const SizedBox(height: 8),
        ],
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(
                child: mapa ? _Mapa(c: this) : (cronograma ? _Cronograma(c: this) : _Tabla(c: this)),
              ),
              const SizedBox(width: 8),
              if (recursosVisibles)
                SizedBox(
                  width: 280,
                  child: RecursosPanel(
                    recursos: recursos,
                    traslados: traslados,
                    analisis: analisis,
                    ahora: ahora,
                    cargando: cargandoRecursos,
                    onAsignar: (List<String> ids, RecursoTurno r) => acciones.asignar(ids, r.conductorConVehiculo),
                    onAbrirJornada: (RecursoTurno r) => _abrirJornada(context, r),
                    onRecargar: onRecargarRecursos,
                    onCerrar: onToggleRecursos,
                  ),
                )
              else
                _PanelPlegado(onAbrir: onToggleRecursos),
            ],
          ),
        ),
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

/// Abre el detalle de la jornada del conductor `r`
extension on PlanificarServiciosContenido {
  void _abrirJornada(BuildContext context, RecursoTurno r) {
    final TrasladoRowBuilder detalle = TrasladoRowBuilder(
      serviciosPorTraslado: serviciosPorTraslado,
      localidadesPorId: aux.localidadesPorId,
      personalPorId: aux.personalPorId,
      localidadesPorNombreHospital: aux.localidadesPorNombreHospital,
      trasladosSeleccionados: seleccionados,
      context: context,
      onEditarServicio: onEditarServicio,
    );
    JornadaConductorDialog.show(
      context: context,
      recurso: r,
      recursos: recursos,
      dia: selectedDay,
      ahora: ahora,
      acciones: acciones,
      onDetalle: detalle.mostrarDetalles,
    );
  }
}

/// Vista de tabla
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
    );
  }
}

/// Vista de cronograma
class _Cronograma extends StatelessWidget {
  const _Cronograma({required this.c});

  final PlanificarServiciosContenido c;

  @override
  Widget build(BuildContext context) {
    final TrasladoRowBuilder detalle = TrasladoRowBuilder(
      serviciosPorTraslado: c.serviciosPorTraslado,
      localidadesPorId: c.aux.localidadesPorId,
      personalPorId: c.aux.personalPorId,
      localidadesPorNombreHospital: c.aux.localidadesPorNombreHospital,
      trasladosSeleccionados: c.seleccionados,
      context: context,
      onEditarServicio: c.onEditarServicio,
    );
    return PlanificarCronograma(
      traslados: c.traslados,
      recursos: c.recursos,
      analisis: c.analisis,
      paciente: c.acciones.paciente,
      ahora: c.ahora,
      onAsignar: (List<String> ids, RecursoTurno r) => c.acciones.asignar(ids, r.conductorConVehiculo),
      onDesasignar: c.acciones.desasignar,
      onDetalle: detalle.mostrarDetalles,
    );
  }
}

/// Vista de mapa
class _Mapa extends StatelessWidget {
  const _Mapa({required this.c});

  final PlanificarServiciosContenido c;

  @override
  Widget build(BuildContext context) {
    final TrasladoRowBuilder detalle = TrasladoRowBuilder(
      serviciosPorTraslado: c.serviciosPorTraslado,
      localidadesPorId: c.aux.localidadesPorId,
      personalPorId: c.aux.personalPorId,
      localidadesPorNombreHospital: c.aux.localidadesPorNombreHospital,
      trasladosSeleccionados: c.seleccionados,
      context: context,
      onEditarServicio: c.onEditarServicio,
    );
    return PlanificarMapa(
      traslados: c.traslados,
      analisis: c.analisis,
      valores: c.acciones.valores,
      onDetalle: detalle.mostrarDetalles,
    );
  }
}

/// Tira estrecha para volver a abrir el panel de conductores
class _PanelPlegado extends StatelessWidget {
  const _PanelPlegado({required this.onAbrir});

  final VoidCallback onAbrir;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Mostrar conductores de turno',
      child: InkWell(
        onTap: onAbrir,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          width: 32,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AppColors.gray200),
          ),
          child: const Column(
            children: <Widget>[
              SizedBox(height: 10),
              Icon(Icons.keyboard_double_arrow_left, size: 18, color: AppColors.gray600),
              SizedBox(height: 10),
              RotatedBox(
                quarterTurns: 1,
                child: Text(
                  'CONDUCTORES',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.gray600,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
