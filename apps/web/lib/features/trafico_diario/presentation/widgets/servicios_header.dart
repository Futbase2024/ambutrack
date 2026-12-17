import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form.dart';
import 'package:ambutrack_web/core/widgets/gestion_frame/gestion_frame.dart';
import 'package:ambutrack_web/features/contratos/presentation/contrato_etiqueta.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/bloc/trafico_diario_bloc.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/bloc/trafico_diario_event.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/bloc/trafico_diario_state.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificar_vista_prefs.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/generate_traslados_button.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_barra_boton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

/// Inicio de la barra de la planificación: día (anterior/siguiente,
/// calendario al pulsar la fecha), "Hoy" y contrato
class PlanificarBarraFecha extends StatelessWidget {
  const PlanificarBarraFecha({
    required this.selectedDay,
    required this.onDayChanged,
    required this.contratoId,
    required this.contratos,
    required this.hospitalesPorId,
    required this.onContratoChanged,
    super.key,
  });

  final DateTime selectedDay;
  final ValueChanged<DateTime> onDayChanged;

  /// Contrato filtrado ('' = todos)
  final String contratoId;
  final List<ContratoEntity> contratos;
  final Map<String, String> hospitalesPorId;
  final ValueChanged<String> onContratoChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        GestionPeriodNavigator(
          label: DateFormat('EEE dd/MM/yyyy', 'es_ES').format(selectedDay).toUpperCase(),
          previousTooltip: 'Día anterior',
          nextTooltip: 'Día siguiente',
          onPrevious: () => onDayChanged(selectedDay.subtract(const Duration(days: 1))),
          onNext: () => onDayChanged(selectedDay.add(const Duration(days: 1))),
          onLabelTap: () => _mostrarSelectorFecha(context),
        ),
        const SizedBox(width: 2),
        PlanificarBarraBoton(icon: Icons.today, tooltip: 'Ir a hoy', onPressed: () => onDayChanged(DateTime.now())),
        const PlanificarBarraSeparador(),
        if (contratos.isNotEmpty) ...<Widget>[
          Tooltip(
            message: 'Contrato',
            child: GestionCompactSelect<String>(
              value: contratoId,
              options: <GestionOption<String>>[
                const GestionOption<String>('', 'Todos los contratos'),
                for (final ContratoEntity c in contratos)
                  GestionOption<String>(c.id, contratoEtiqueta(c, hospitalesPorId)),
              ],
              onChanged: onContratoChanged,
            ),
          ),
          const PlanificarBarraSeparador(),
        ],
      ],
    );
  }

  Future<void> _mostrarSelectorFecha(BuildContext context) async {
    final DateTime? fecha = await showDatePicker(
      context: context,
      initialDate: selectedDay,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      locale: const Locale('es', 'ES'),
      builder: (BuildContext context, Widget? child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: AppColors.primary, onSurface: AppColors.textPrimaryLight),
          ),
          child: child!,
        );
      },
    );
    if (fecha != null) {
      onDayChanged(fecha);
    }
  }
}

/// Final de la barra de la planificación: vistas, panel de conductores,
/// pantalla completa y "Generar traslados" (con aviso si quedan pocos días)
class PlanificarBarraAcciones extends StatelessWidget {
  const PlanificarBarraAcciones({
    required this.show14DaysView,
    required this.onToggle14DaysView,
    required this.cronograma,
    required this.onToggleCronograma,
    required this.mapa,
    required this.onToggleMapa,
    required this.posicionPanel,
    required this.onPosicionPanel,
    required this.pantallaCompleta,
    required this.onTogglePantallaCompleta,
    super.key,
  });

  final bool show14DaysView;
  final VoidCallback onToggle14DaysView;
  final bool cronograma;
  final VoidCallback onToggleCronograma;
  final bool mapa;
  final VoidCallback onToggleMapa;
  final PosicionPanelRecursos posicionPanel;
  final ValueChanged<PosicionPanelRecursos> onPosicionPanel;
  final bool pantallaCompleta;
  final VoidCallback onTogglePantallaCompleta;

  @override
  Widget build(BuildContext context) {
    final (bool generando, bool refrescando, DateTime? hasta) = context
        .select<TraficoDiarioBloc, (bool, bool, DateTime?)>(
          (TraficoDiarioBloc bloc) => bloc.state.maybeWhen(
            loaded:
                (
                  List<TrasladoEntity> t,
                  String q,
                  String? e,
                  String? c,
                  bool isRefreshing,
                  bool isGenerating,
                  DateTime? generadosHasta,
                  String? x,
                ) => (isGenerating, isRefreshing, generadosHasta),
            orElse: () => (false, false, null),
          ),
        );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        const PlanificarBarraSeparador(),
        PlanificarBarraBoton(
          icon: Icons.refresh,
          tooltip: refrescando ? 'Actualizando…' : 'Actualizar traslados del día',
          onPressed: refrescando || generando
              ? null
              : () => context.read<TraficoDiarioBloc>().add(const TraficoDiarioEvent.refreshRequested()),
        ),
        PlanificarBarraBoton(
          icon: Icons.calendar_view_week,
          tooltip: show14DaysView ? 'Ocultar vista de 14 días' : 'Ver 14 días',
          activo: show14DaysView,
          onPressed: onToggle14DaysView,
        ),
        PlanificarBarraBoton(
          icon: Icons.view_timeline_outlined,
          tooltip: cronograma ? 'Volver a la tabla' : 'Ver cronograma por conductor',
          activo: cronograma,
          onPressed: onToggleCronograma,
        ),
        PlanificarBarraBoton(
          icon: Icons.map_outlined,
          tooltip: mapa ? 'Cerrar mapa' : 'Ver mapa',
          activo: mapa,
          onPressed: onToggleMapa,
        ),
        _MenuPanel(posicion: posicionPanel, onChanged: onPosicionPanel),
        PlanificarBarraBoton(
          icon: pantallaCompleta ? Icons.fullscreen_exit : Icons.fullscreen,
          tooltip: pantallaCompleta ? 'Salir de pantalla completa (Esc)' : 'Pantalla completa',
          activo: pantallaCompleta,
          onPressed: onTogglePantallaCompleta,
        ),
        const PlanificarBarraSeparador(),
        if (hasta != null) _AvisoGeneracion(hasta: hasta),
        _BotonGenerar(generando: generando, hasta: hasta),
      ],
    );
  }
}

/// Elige dónde va el panel de conductores (derecha, abajo u oculto)
class _MenuPanel extends StatelessWidget {
  const _MenuPanel({required this.posicion, required this.onChanged});

  final PosicionPanelRecursos posicion;
  final ValueChanged<PosicionPanelRecursos> onChanged;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<PosicionPanelRecursos>(
      tooltip: 'Conductores de turno: ${posicion.label.toLowerCase()}',
      position: PopupMenuPosition.under,
      onSelected: onChanged,
      itemBuilder: (BuildContext context) => <PopupMenuEntry<PosicionPanelRecursos>>[
        for (final PosicionPanelRecursos p in PosicionPanelRecursos.values)
          PopupMenuItem<PosicionPanelRecursos>(
            value: p,
            height: 34,
            child: Row(
              children: <Widget>[
                Icon(p.icon, size: 17, color: p == posicion ? AppColors.primary : AppColors.gray600),
                const SizedBox(width: 10),
                Text(p.label, style: const TextStyle(fontSize: 13)),
                if (p == posicion) ...<Widget>[
                  const SizedBox(width: 10),
                  const Icon(Icons.check, size: 16, color: AppColors.primary),
                ],
              ],
            ),
          ),
      ],
      child: PlanificarBarraBoton(
        icon: Icons.groups_outlined,
        activo: posicion != PosicionPanelRecursos.oculto,
        conFlecha: true,
      ),
    );
  }
}

/// Icono de aviso si los traslados generados caducan en menos de 3 días
class _AvisoGeneracion extends StatelessWidget {
  const _AvisoGeneracion({required this.hasta});

  final DateTime hasta;

  @override
  Widget build(BuildContext context) {
    final int dias = hasta.difference(DateTime.now()).inDays;
    if (dias >= 3) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Tooltip(
        message:
            'Traslados generados solo hasta el ${DateFormat('dd/MM/yyyy').format(hasta)} '
            '(quedan ${dias < 0 ? 0 : dias} días): se recomienda regenerar',
        child: const Icon(Icons.warning_amber_rounded, size: 18, color: AppColors.warning),
      ),
    );
  }
}

/// "Generar 14 días" con confirmación; el tooltip dice hasta cuándo hay generados
class _BotonGenerar extends StatelessWidget {
  const _BotonGenerar({required this.generando, required this.hasta});

  final bool generando;
  final DateTime? hasta;

  Future<void> _generar(BuildContext context) async {
    final bool confirmado = await confirmarGeneracionTraslados(context);
    if (confirmado && context.mounted) {
      context.read<TraficoDiarioBloc>().add(const TraficoDiarioEvent.generarTrasladosRequested());
    }
  }

  @override
  Widget build(BuildContext context) {
    final DateTime? h = hasta;
    return Tooltip(
      message: h == null
          ? 'Generar los traslados de los próximos 14 días'
          : 'Traslados generados hasta el ${DateFormat('dd/MM/yyyy').format(h)}',
      child: FilledButton.icon(
        onPressed: generando ? null : () => _generar(context),
        icon: const Icon(Icons.event_repeat_rounded, size: 15),
        label: Text(generando ? 'Generando…' : 'Generar 14 días'),
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          minimumSize: const Size(0, 28),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        ),
      ),
    );
  }
}
