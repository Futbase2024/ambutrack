import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_typography.dart';
import 'package:ambutrack_web/features/home/presentation/widgets/panel/panel_card.dart';
import 'package:ambutrack_web/features/planificacion_ausencias/presentation/models/plan_franja.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

final DateFormat _diaMes = DateFormat('dd/MM');
final DateFormat _diaMesAnio = DateFormat('dd/MM/yyyy');

/// Solicitud pendiente con el nombre ya resuelto
class PlanPendiente {
  const PlanPendiente({required this.franja, required this.nombre});

  final PlanFranja franja;
  final String nombre;
}

/// Panel lateral con las solicitudes pendientes de aprobar
class PlanPendientesPanel extends StatelessWidget {
  const PlanPendientesPanel({
    required this.pendientes,
    required this.onAprobar,
    required this.onRechazar,
    required this.onAbrir,
    super.key,
  });

  final List<PlanPendiente> pendientes;
  final ValueChanged<PlanPendiente> onAprobar;
  final ValueChanged<PlanPendiente> onRechazar;
  final ValueChanged<PlanPendiente> onAbrir;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 360,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(left: BorderSide(color: AppColors.outline)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.outline))),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text('Solicitudes pendientes (${pendientes.length})', style: AppTypography.bodySemibold),
                ),
                if (pendientes.isNotEmpty)
                  Text(
                    'Requiere revisión',
                    style: AppTypography.label.copyWith(color: AppColors.warning, fontWeight: FontWeight.w600),
                  ),
              ],
            ),
          ),
          Expanded(
            child: pendientes.isEmpty
                ? const _SinPendientes()
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: pendientes.length,
                    separatorBuilder: (BuildContext _, int _) => const SizedBox(height: 12),
                    itemBuilder: (BuildContext _, int i) => _SolicitudCard(
                      pendiente: pendientes[i],
                      onAprobar: () => onAprobar(pendientes[i]),
                      onRechazar: () => onRechazar(pendientes[i]),
                      onAbrir: () => onAbrir(pendientes[i]),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _SolicitudCard extends StatelessWidget {
  const _SolicitudCard({
    required this.pendiente,
    required this.onAprobar,
    required this.onRechazar,
    required this.onAbrir,
  });

  final PlanPendiente pendiente;
  final VoidCallback onAprobar;
  final VoidCallback onRechazar;
  final VoidCallback onAbrir;

  @override
  Widget build(BuildContext context) {
    final PlanFranja f = pendiente.franja;
    return Material(
      color: AppColors.surfacePage,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: AppColors.outline),
      ),
      child: InkWell(
        onTap: onAbrir,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      pendiente.nombre,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.tableCell.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  PanelPill(
                    text: '${f.dias} ${f.dias == 1 ? 'día' : 'días'}',
                    color: AppColors.warning,
                    background: AppColors.warningSoft,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: <Widget>[
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(color: f.color, borderRadius: BorderRadius.circular(2)),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      f.etiqueta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.tableCell.copyWith(color: AppColors.onSurfaceMuted),
                    ),
                  ),
                  Text(' · ', style: AppTypography.tableCell.copyWith(color: AppColors.onSurfaceMuted)),
                  Text(
                    '${_diaMes.format(f.inicio)} – ${_diaMesAnio.format(f.fin)}',
                    style: AppTypography.monoSm.copyWith(color: AppColors.onSurface),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onRechazar,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: AppColors.outlineStrong),
                        minimumSize: const Size(0, 32),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                      ),
                      child: const Text('Rechazar'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: onAprobar,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.success,
                        minimumSize: const Size(0, 32),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                      ),
                      child: const Text('Aprobar'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SinPendientes extends StatelessWidget {
  const _SinPendientes();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(Icons.task_alt_rounded, size: 40, color: AppColors.success),
            const SizedBox(height: 8),
            Text('Todo revisado', style: AppTypography.bodySemibold),
            const SizedBox(height: 4),
            Text(
              'No hay solicitudes de vacaciones ni ausencias pendientes.',
              textAlign: TextAlign.center,
              style: AppTypography.tableCell.copyWith(color: AppColors.onSurfaceMuted),
            ),
          ],
        ),
      ),
    );
  }
}
