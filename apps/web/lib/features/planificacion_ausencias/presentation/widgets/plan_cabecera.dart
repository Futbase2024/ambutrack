import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_typography.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Elemento de la leyenda (tipo de periodo y su color)
class PlanLeyendaItem {
  const PlanLeyendaItem({required this.etiqueta, required this.color});

  final String etiqueta;
  final Color color;
}

/// Título, leyenda de colores y barra de herramientas (mes, búsqueda, accesos)
class PlanCabecera extends StatelessWidget {
  const PlanCabecera({
    required this.mes,
    required this.leyenda,
    required this.onMes,
    required this.busqueda,
    required this.onVacaciones,
    required this.onAusencias,
    super.key,
  });

  final DateTime mes;
  final List<PlanLeyendaItem> leyenda;

  /// Cambia el mes mostrado (primer día del mes)
  final ValueChanged<DateTime> onMes;
  final TextEditingController busqueda;
  final VoidCallback onVacaciones;
  final VoidCallback onAusencias;

  @override
  Widget build(BuildContext context) {
    final String mesTexto = DateFormat('MMMM yyyy', 'es_ES').format(mes);
    final DateTime hoy = DateTime.now();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Wrap(
          spacing: 24,
          runSpacing: 12,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: <Widget>[
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Planificación de vacaciones y ausencias', style: AppTypography.pageTitle),
                Text(
                  '${mesTexto[0].toUpperCase()}${mesTexto.substring(1)} · Vista Gantt por trabajador',
                  style: AppTypography.body.copyWith(color: AppColors.onSurfaceMuted),
                ),
              ],
            ),
            Wrap(
              spacing: 16,
              runSpacing: 6,
              children: <Widget>[
                for (final PlanLeyendaItem l in leyenda) _Leyenda(item: l),
                const _LeyendaPendiente(),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 16,
          runSpacing: 8,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                _BotonIcono(
                  icon: Icons.chevron_left_rounded,
                  tooltip: 'Mes anterior',
                  onTap: () => onMes(DateTime(mes.year, mes.month - 1)),
                ),
                const SizedBox(width: 4),
                OutlinedButton(
                  onPressed: () => onMes(DateTime(hoy.year, hoy.month)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.onSurface,
                    side: const BorderSide(color: AppColors.outlineStrong),
                    minimumSize: const Size(0, 36),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: const Text('Hoy'),
                ),
                const SizedBox(width: 4),
                _BotonIcono(
                  icon: Icons.chevron_right_rounded,
                  tooltip: 'Mes siguiente',
                  onTap: () => onMes(DateTime(mes.year, mes.month + 1)),
                ),
                const SizedBox(width: 16),
                SizedBox(
                  width: 240,
                  height: 36,
                  child: TextField(
                    controller: busqueda,
                    style: AppTypography.tableCell,
                    decoration: InputDecoration(
                      hintText: 'Buscar trabajador…',
                      prefixIcon: const Icon(Icons.search_rounded, size: 18),
                      isDense: true,
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: EdgeInsets.zero,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: AppColors.outline),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: AppColors.outline),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                TextButton.icon(
                  onPressed: onVacaciones,
                  icon: const Icon(Icons.beach_access_outlined, size: 18),
                  label: const Text('Gestionar vacaciones'),
                ),
                const SizedBox(width: 4),
                TextButton.icon(
                  onPressed: onAusencias,
                  icon: const Icon(Icons.event_busy_outlined, size: 18),
                  label: const Text('Gestionar ausencias'),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

class _Leyenda extends StatelessWidget {
  const _Leyenda({required this.item});

  final PlanLeyendaItem item;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: item.color, borderRadius: BorderRadius.circular(3)),
        ),
        const SizedBox(width: 6),
        Text(item.etiqueta, style: AppTypography.tableCell),
      ],
    );
  }
}

class _LeyendaPendiente extends StatelessWidget {
  const _LeyendaPendiente();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: AppColors.surfaceSubtle,
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: AppColors.onSurfaceMuted),
          ),
        ),
        const SizedBox(width: 6),
        Text('Pendiente de aprobar', style: AppTypography.tableCell.copyWith(color: AppColors.onSurfaceMuted)),
      ],
    );
  }
}

class _BotonIcono extends StatelessWidget {
  const _BotonIcono({required this.icon, required this.tooltip, required this.onTap});

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton.outlined(
      tooltip: tooltip,
      onPressed: onTap,
      icon: Icon(icon, size: 20),
      style: IconButton.styleFrom(
        foregroundColor: AppColors.onSurface,
        side: const BorderSide(color: AppColors.outlineStrong),
        minimumSize: const Size(36, 36),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}
