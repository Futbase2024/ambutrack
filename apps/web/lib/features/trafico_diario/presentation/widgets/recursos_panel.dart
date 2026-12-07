import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificacion_analisis.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recurso_turno.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/presencia_badge.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/recursos_panel_partes.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/servicios_table.dart';
import 'package:flutter/material.dart';

/// Panel lateral con los conductores de turno del día (y su vehículo).
///
/// Se arrastran traslados de la rejilla (o del cronograma) sobre un
/// conductor para asignárselos. Si el vehículo no admite lo que necesita el
/// paciente (camilla), no deja soltarlos.
class RecursosPanel extends StatelessWidget {
  const RecursosPanel({
    required this.recursos,
    required this.traslados,
    required this.analisis,
    required this.ahora,
    required this.cargando,
    required this.onAsignar,
    required this.onAbrirJornada,
    required this.onRecargar,
    required this.onCerrar,
    super.key,
  });

  final List<RecursoTurno> recursos;
  final List<TrasladoEntity> traslados;
  final PlanificacionAnalisis analisis;

  /// Hora actual (para el estado de fichaje: retraso, etc.)
  final DateTime ahora;
  final bool cargando;
  final void Function(List<String> ids, RecursoTurno recurso) onAsignar;

  /// Clic en un conductor: abre el detalle de su jornada
  final ValueChanged<RecursoTurno> onAbrirJornada;
  final VoidCallback onRecargar;
  final VoidCallback onCerrar;

  @override
  Widget build(BuildContext context) {
    final Map<String, TrasladoEntity> porId = <String, TrasladoEntity>{
      for (final TrasladoEntity t in traslados) t.id: t,
    };
    // Primero los que están trabajando; después por hora de inicio del turno
    final List<RecursoTurno> orden = List<RecursoTurno>.of(recursos)
      ..sort((RecursoTurno a, RecursoTurno b) {
        final int p = a.presencia(ahora).estado.prioridad.compareTo(b.presencia(ahora).estado.prioridad);
        return p != 0 ? p : (a.inicio ?? DateTime(0)).compareTo(b.inicio ?? DateTime(0));
      });
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.gray200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _PanelHeader(total: recursos.length, onRecargar: onRecargar, onCerrar: onCerrar),
          Expanded(
            child: cargando
                ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
                : recursos.isEmpty
                ? const _SinRecursos()
                : ListView.separated(
                    padding: const EdgeInsets.all(8),
                    itemCount: orden.length,
                    separatorBuilder: (BuildContext context, int i) => const SizedBox(height: 6),
                    itemBuilder: (BuildContext context, int i) => _RecursoTile(
                      recurso: orden[i],
                      ahora: ahora,
                      asignados: traslados
                          .where(
                            (TrasladoEntity t) =>
                                t.idConductor == orden[i].idConductor &&
                                GrupoPlanificacion.of(t) != GrupoPlanificacion.cancelados,
                          )
                          .toList(),
                      porId: porId,
                      onAsignar: onAsignar,
                      onAbrir: () => onAbrirJornada(orden[i]),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _PanelHeader extends StatelessWidget {
  const _PanelHeader({required this.total, required this.onRecargar, required this.onCerrar});

  final int total;
  final VoidCallback onRecargar;
  final VoidCallback onCerrar;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.gray200)),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.groups_outlined, size: 18, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Conductores de turno ($total)',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.gray900),
            ),
          ),
          IconButton(
            tooltip: 'Recargar turnos',
            visualDensity: VisualDensity.compact,
            onPressed: onRecargar,
            icon: const Icon(Icons.refresh, size: 18, color: AppColors.gray600),
          ),
          IconButton(
            tooltip: 'Ocultar panel',
            visualDensity: VisualDensity.compact,
            onPressed: onCerrar,
            icon: const Icon(Icons.keyboard_double_arrow_right, size: 18, color: AppColors.gray600),
          ),
        ],
      ),
    );
  }
}

class _SinRecursos extends StatelessWidget {
  const _SinRecursos();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Icon(Icons.event_busy_outlined, size: 36, color: AppColors.gray300),
          SizedBox(height: 8),
          Text(
            'No hay conductores con turno y vehículo este día',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, color: AppColors.gray500),
          ),
        ],
      ),
    );
  }
}

/// Un conductor: recibe traslados arrastrados
class _RecursoTile extends StatelessWidget {
  const _RecursoTile({
    required this.recurso,
    required this.ahora,
    required this.asignados,
    required this.porId,
    required this.onAsignar,
    required this.onAbrir,
  });

  final RecursoTurno recurso;
  final DateTime ahora;
  final List<TrasladoEntity> asignados;
  final Map<String, TrasladoEntity> porId;
  final void Function(List<String> ids, RecursoTurno recurso) onAsignar;
  final VoidCallback onAbrir;

  /// Motivo por el que no se pueden soltar aquí (null = se puede)
  String? _rechazo(TrasladosArrastrados data) {
    final bool camilla = data.ids.any((String id) => porId[id]?.requiereCamilla ?? false);
    if (camilla && recurso.sinCamilla) {
      return 'El vehículo ${recurso.matricula} no lleva camilla';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return DragTarget<TrasladosArrastrados>(
      onWillAcceptWithDetails: (DragTargetDetails<TrasladosArrastrados> d) => _rechazo(d.data) == null,
      onAcceptWithDetails: (DragTargetDetails<TrasladosArrastrados> d) => onAsignar(d.data.ids, recurso),
      builder: (BuildContext context, List<TrasladosArrastrados?> ok, List<dynamic> rejected) {
        final String? motivo = rejected.whereType<TrasladosArrastrados>().map(_rechazo).nonNulls.firstOrNull;
        final Color borde = ok.isNotEmpty
            ? AppColors.primary
            : motivo != null
            ? AppColors.error
            : AppColors.gray200;
        return Tooltip(
          message: 'Ver la jornada completa',
          waitDuration: const Duration(milliseconds: 600),
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: onAbrir,
              child: RecursoTileCaja(
                ok: ok.isNotEmpty,
                motivo: motivo,
                borde: borde,
                child: _RecursoInfo(
                  recurso: recurso,
                  ahora: ahora,
                  asignados: asignados,
                  motivo: motivo,
                  soltando: ok.isNotEmpty,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RecursoInfo extends StatelessWidget {
  const _RecursoInfo({
    required this.recurso,
    required this.ahora,
    required this.asignados,
    required this.motivo,
    required this.soltando,
  });

  final RecursoTurno recurso;
  final DateTime ahora;
  final List<TrasladoEntity> asignados;
  final String? motivo;
  final bool soltando;

  static String _hhmm(DateTime? d) =>
      d == null ? '--:--' : '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final List<TrasladoEntity> orden = List<TrasladoEntity>.of(asignados)
      ..sort(
        (TrasladoEntity a, TrasladoEntity b) =>
            (a.horaProgramada ?? DateTime(0)).compareTo(b.horaProgramada ?? DateTime(0)),
      );
    final String horas = orden.map((TrasladoEntity t) => _hhmm(t.horaProgramada?.toLocal())).join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                recurso.nombreConductor,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.gray900),
              ),
            ),
            RecursoContador(valor: asignados.length),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: <Widget>[
            const Icon(Icons.local_shipping_outlined, size: 14, color: AppColors.gray500),
            const SizedBox(width: 4),
            Text(recurso.matricula, style: const TextStyle(fontSize: 12, color: AppColors.gray700)),
            const SizedBox(width: 8),
            if ((recurso.capacidadCamilla ?? 0) > 0)
              const Tooltip(
                message: 'Lleva camilla',
                child: Icon(Icons.airline_seat_flat, size: 14, color: AppColors.secondary),
              ),
            if (recurso.tieneSillaElectrica ?? false)
              const Tooltip(
                message: 'Silla eléctrica',
                child: Icon(Icons.accessible, size: 14, color: AppColors.secondary),
              ),
            const Spacer(),
            Text(
              '${_hhmm(recurso.inicio)}–${_hhmm(recurso.fin)}',
              style: const TextStyle(fontSize: 11.5, color: AppColors.gray500),
            ),
          ],
        ),
        if (recurso.fichajesCargados) ...<Widget>[
          const SizedBox(height: 6),
          PresenciaBadge(presencia: recurso.presencia(ahora)),
        ],
        if (recurso.vehiculoCambiado) ...<Widget>[
          const SizedBox(height: 4),
          VehiculoCambiadoAviso(matriculaReal: recurso.fichaje?.matriculaReal),
        ],
        if (horas.isNotEmpty) ...<Widget>[
          const SizedBox(height: 4),
          Text(
            horas,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11.5, color: AppColors.primary),
          ),
        ],
        if (motivo != null || soltando) ...<Widget>[
          const SizedBox(height: 4),
          Text(
            motivo ?? 'Suelta para asignar',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: motivo != null ? AppColors.error : AppColors.primary,
            ),
          ),
        ],
      ],
    );
  }
}
