import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recurso_turno.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/presencia_badge.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/recursos_panel_inferior_partes.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/recursos_panel_partes.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/servicios_table.dart';
import 'package:material_ui/material_ui.dart';

/// Panel de conductores colocado debajo de la rejilla:
///
/// ```
/// VEHÍCULOS EN TURNO (n)                  │ OCUPACIÓN · 5599NTG · NOMBRE   [Ver jornada]
/// ● MATR.  CONDUCTOR     TURNO       Nº ▕██│ HORA I/V PACIENTE  RECORRIDO   ESTADO
/// ```
///
/// Se sueltan traslados arrastrados sobre un vehículo para asignarlos; al
/// pulsar uno se ve su ocupación a la derecha; doble clic abre su jornada.
class RecursosPanelInferior extends StatefulWidget {
  const RecursosPanelInferior({
    required this.recursos,
    required this.traslados,
    required this.ahora,
    required this.cargando,
    required this.paciente,
    required this.recorrido,
    required this.onAsignar,
    required this.onAbrirJornada,
    required this.onDetalle,
    required this.onRecargar,
    super.key,
  });

  final List<RecursoTurno> recursos;
  final List<TrasladoEntity> traslados;
  final DateTime ahora;
  final bool cargando;

  /// Nombre del paciente y "ORIGEN → DESTINO" de un traslado
  final String Function(TrasladoEntity t) paciente;
  final String Function(TrasladoEntity t) recorrido;
  final void Function(List<String> ids, RecursoTurno recurso) onAsignar;
  final ValueChanged<RecursoTurno> onAbrirJornada;
  final ValueChanged<TrasladoEntity> onDetalle;
  final VoidCallback onRecargar;

  @override
  State<RecursosPanelInferior> createState() => _RecursosPanelInferiorState();
}

class _RecursosPanelInferiorState extends State<RecursosPanelInferior> {
  /// Conductor cuya ocupación se ve a la derecha (null = el primero)
  String? _seleccionado;

  @override
  Widget build(BuildContext context) {
    final List<RecursoTurno> orden = ordenarRecursos(widget.recursos, widget.ahora);
    final RecursoTurno? actual =
        orden.where((RecursoTurno r) => r.idConductor == _seleccionado).firstOrNull ?? orden.firstOrNull;
    final Map<String, TrasladoEntity> porId = <String, TrasladoEntity>{
      for (final TrasladoEntity t in widget.traslados) t.id: t,
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.gray200),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                PanelInferiorTitulo(
                  titulo: 'VEHÍCULOS EN TURNO (${orden.length})',
                  accion: IconButton(
                    tooltip: 'Recargar turnos',
                    visualDensity: VisualDensity.compact,
                    iconSize: 16,
                    onPressed: widget.onRecargar,
                    icon: const Icon(Icons.refresh, color: AppColors.gray600),
                  ),
                ),
                const _CabeceraVehiculos(),
                Expanded(
                  child: _ListaVehiculos(
                    panel: widget,
                    orden: orden,
                    actual: actual,
                    porId: porId,
                    onSeleccionar: (RecursoTurno r) => setState(() => _seleccionado = r.idConductor),
                  ),
                ),
              ],
            ),
          ),
          const VerticalDivider(width: 1, color: AppColors.gray200),
          Expanded(
            flex: 6,
            child: actual == null
                ? const SizedBox.shrink()
                : OcupacionRecurso(
                    recurso: actual,
                    traslados: trasladosDeRecurso(actual, widget.traslados),
                    paciente: widget.paciente,
                    recorrido: widget.recorrido,
                    onAbrirJornada: () => widget.onAbrirJornada(actual),
                    onDetalle: widget.onDetalle,
                  ),
          ),
        ],
      ),
    );
  }
}

/// Lista de vehículos en turno (filas de 26 px)
class _ListaVehiculos extends StatelessWidget {
  const _ListaVehiculos({
    required this.panel,
    required this.orden,
    required this.actual,
    required this.porId,
    required this.onSeleccionar,
  });

  final RecursosPanelInferior panel;
  final List<RecursoTurno> orden;
  final RecursoTurno? actual;
  final Map<String, TrasladoEntity> porId;
  final ValueChanged<RecursoTurno> onSeleccionar;

  @override
  Widget build(BuildContext context) {
    if (panel.cargando) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 2));
    }
    if (orden.isEmpty) {
      return const Center(
        child: Text(
          'No hay conductores con turno y vehículo este día',
          style: TextStyle(fontSize: 12, color: AppColors.gray500),
        ),
      );
    }
    return ListView.builder(
      itemExtent: 26,
      itemCount: orden.length,
      itemBuilder: (BuildContext context, int i) {
        final RecursoTurno r = orden[i];
        return _FilaVehiculo(
          recurso: r,
          ahora: panel.ahora,
          seleccionado: r.idConductor == actual?.idConductor,
          asignados: trasladosDeRecurso(r, panel.traslados),
          porId: porId,
          onTap: () => onSeleccionar(r),
          onDoubleTap: () => panel.onAbrirJornada(r),
          onAsignar: panel.onAsignar,
        );
      },
    );
  }
}

class _CabeceraVehiculos extends StatelessWidget {
  const _CabeceraVehiculos();

  @override
  Widget build(BuildContext context) {
    return const PanelInferiorCabecera(
      columnas: <(String, int?, double?)>[
        ('', null, 16),
        ('MATR.', null, 70),
        ('CONDUCTOR', 3, null),
        ('TURNO', null, 84),
        ('Nº', null, 26),
        ('OCUPACIÓN', 2, null),
      ],
    );
  }
}

/// Un vehículo: recibe traslados arrastrados y muestra su ocupación en miniatura
class _FilaVehiculo extends StatelessWidget {
  const _FilaVehiculo({
    required this.recurso,
    required this.ahora,
    required this.seleccionado,
    required this.asignados,
    required this.porId,
    required this.onTap,
    required this.onDoubleTap,
    required this.onAsignar,
  });

  final RecursoTurno recurso;
  final DateTime ahora;
  final bool seleccionado;
  final List<TrasladoEntity> asignados;
  final Map<String, TrasladoEntity> porId;
  final VoidCallback onTap;
  final VoidCallback onDoubleTap;
  final void Function(List<String> ids, RecursoTurno recurso) onAsignar;

  static String _hhmm(DateTime? d) =>
      d == null ? '--:--' : '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final (String presencia, String ayuda, Color color, IconData _) = recurso.presencia(ahora).visual;
    return DragTarget<TrasladosArrastrados>(
      onWillAcceptWithDetails: (DragTargetDetails<TrasladosArrastrados> d) =>
          motivoRechazoArrastre(recurso, d.data, porId) == null,
      onAcceptWithDetails: (DragTargetDetails<TrasladosArrastrados> d) => onAsignar(d.data.ids, recurso),
      builder: (BuildContext context, List<TrasladosArrastrados?> ok, List<dynamic> rechazados) {
        final String? motivo = rechazados
            .whereType<TrasladosArrastrados>()
            .map((TrasladosArrastrados d) => motivoRechazoArrastre(recurso, d, porId))
            .nonNulls
            .firstOrNull;
        final Color fondo = ok.isNotEmpty
            ? AppColors.primarySurface
            : motivo != null
            ? AppColors.error.withValues(alpha: 0.08)
            : seleccionado
            ? AppColors.gray100
            : Colors.white;
        return Tooltip(
          message: motivo ?? (ok.isNotEmpty ? 'Suelta para asignar' : '$presencia · doble clic: ver la jornada'),
          waitDuration: const Duration(milliseconds: 700),
          child: InkWell(
            onTap: onTap,
            onDoubleTap: onDoubleTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                color: fondo,
                border: Border(
                  left: BorderSide(color: seleccionado ? AppColors.primary : Colors.transparent, width: 3),
                  bottom: const BorderSide(color: AppColors.gray200, width: 0.5),
                ),
              ),
              child: DefaultTextStyle(
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11.5, color: AppColors.gray900),
                child: Row(
                  children: <Widget>[
                    SizedBox(
                      width: 16,
                      child: Tooltip(
                        message: ayuda,
                        child: Icon(Icons.circle, size: 9, color: color),
                      ),
                    ),
                    SizedBox(
                      width: 70,
                      child: Text(recurso.matricula, style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                    Expanded(flex: 3, child: Text(recurso.nombreConductor.toUpperCase())),
                    SizedBox(width: 84, child: Text('${_hhmm(recurso.inicio)}–${_hhmm(recurso.fin)}')),
                    SizedBox(width: 26, child: Text('${asignados.length}', textAlign: TextAlign.center)),
                    Expanded(
                      flex: 2,
                      child: BarraOcupacion(recurso: recurso, traslados: asignados, ahora: ahora),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
