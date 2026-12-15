import 'package:ambutrack_web/core/theme/app_typography.dart';
import 'package:ambutrack_web/features/ausencias/presentation/widgets/form/solicitud_gestion_utils.dart';
import 'package:ambutrack_web/features/planificacion_ausencias/presentation/models/plan_franja.dart';
import 'package:material_ui/material_ui.dart';

/// Barra de una franja en el Gantt.
///
/// Aprobada: color sólido con texto blanco. Pendiente: fondo claro con borde
/// del mismo color, para distinguir lo que aún no está confirmado.
class PlanGanttBarra extends StatelessWidget {
  const PlanGanttBarra({required this.franja, required this.onTap, super.key});

  final PlanFranja franja;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final PlanFranja f = franja;
    final String texto = '${f.etiqueta} (${f.dias} ${f.dias == 1 ? 'día' : 'días'})';
    return Tooltip(
      message: '$texto${f.pendiente ? ' · Pendiente' : ''}\n${SolicitudGestionUtils.periodo(f.inicio, f.fin)}',
      waitDuration: const Duration(milliseconds: 300),
      child: Material(
        color: f.pendiente ? f.color.withValues(alpha: 0.12) : f.color,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
          side: f.pendiente ? BorderSide(color: f.color, width: 1.2) : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          // En barras de 1–2 días no cabe el texto: solo color y tooltip
          child: LayoutBuilder(
            builder: (BuildContext _, BoxConstraints c) => c.maxWidth < 44
                ? const SizedBox.expand()
                : Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      children: <Widget>[
                        if (f.pendiente) ...<Widget>[
                          Icon(Icons.schedule_rounded, size: 12, color: f.color),
                          const SizedBox(width: 4),
                        ],
                        Expanded(
                          child: Text(
                            texto,
                            maxLines: 1,
                            overflow: TextOverflow.clip,
                            softWrap: false,
                            style: AppTypography.label.copyWith(
                              color: f.pendiente ? f.color : Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
