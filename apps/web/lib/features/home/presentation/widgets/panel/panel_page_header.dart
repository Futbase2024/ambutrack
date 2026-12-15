import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_typography.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Cabecera del panel: título, fecha con resumen del día y acciones
class PanelPageHeader extends StatelessWidget {
  const PanelPageHeader({
    required this.serviciosHoy,
    required this.empresa,
    required this.actualizando,
    required this.onActualizar,
    super.key,
  });

  final int? serviciosHoy;
  final String? empresa;
  final bool actualizando;
  final VoidCallback onActualizar;

  String get _subtitulo {
    final String fecha = DateFormat("EEEE, d 'de' MMMM 'de' y", 'es_ES').format(DateTime.now());
    final StringBuffer b = StringBuffer('${fecha[0].toUpperCase()}${fecha.substring(1)}');
    if (serviciosHoy != null) {
      b.write(' · $serviciosHoy servicios registrados hoy');
      if (empresa != null && empresa!.isNotEmpty) {
        b.write(' en $empresa');
      }
    }
    return b.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Panel de control operativo', style: AppTypography.pageTitle),
            const SizedBox(height: 2),
            Text(_subtitulo, style: AppTypography.body.copyWith(color: AppColors.onSurfaceMuted)),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            OutlinedButton.icon(
              onPressed: actualizando ? null : onActualizar,
              icon: actualizando
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.refresh_rounded, size: 18, color: AppColors.onSurfaceMuted),
              label: Text('Actualizar', style: AppTypography.bodyMedium),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                backgroundColor: Colors.white,
                side: const BorderSide(color: AppColors.outline),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: () => context.go('/servicios/servicios'),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text('Nuevo servicio', style: AppTypography.bodyMedium.copyWith(color: Colors.white)),
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
