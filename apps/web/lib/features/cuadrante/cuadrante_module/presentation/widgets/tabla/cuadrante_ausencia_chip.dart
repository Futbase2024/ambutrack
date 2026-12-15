import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/turnos/domain/services/turno_ausencias_checker.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Color de una ausencia en el cuadrante: bajas en rojo, vacaciones en azul, resto en naranja
Color cuadranteAusenciaColor(PeriodoIndisponibilidad p) {
  if (p.esVacaciones) {
    return AppColors.info;
  }
  return p.motivo.toLowerCase().contains('baja') ? AppColors.error : AppColors.warning;
}

/// "Baja Médica · desde 07/12/2026, hasta el alta" / "Vacaciones · 15/12/2026 – 20/12/2026"
String cuadranteAusenciaTexto(PeriodoIndisponibilidad p) {
  final DateFormat f = DateFormat('dd/MM/yyyy');
  final String motivo = p.esVacaciones ? 'Vacaciones' : p.motivo;
  if (p.fechaFin.year >= AusenciaEntity.fechaFinIndefinida.year) {
    return '$motivo · desde ${f.format(p.fechaInicio)}, hasta el alta';
  }
  return '$motivo · ${f.format(p.fechaInicio)} – ${f.format(p.fechaFin)}';
}

/// Marca de ausencia en la celda de un día del cuadrante.
///
/// Sin turnos ocupa la celda; con turnos ([conTurnos]) es una franja fina encima
/// para avisar del conflicto (tiene turno ese día pese a la ausencia).
class CuadranteAusenciaChip extends StatelessWidget {
  const CuadranteAusenciaChip({required this.periodo, this.conTurnos = false, super.key});

  final PeriodoIndisponibilidad periodo;
  final bool conTurnos;

  @override
  Widget build(BuildContext context) {
    final Color color = cuadranteAusenciaColor(periodo);
    final String motivo = periodo.esVacaciones ? 'Vacaciones' : periodo.motivo;
    return Tooltip(
      message: conTurnos
          ? '${cuadranteAusenciaTexto(periodo)}\n⚠️ Tiene turno este día pese a la ausencia'
          : cuadranteAusenciaTexto(periodo),
      child: Container(
        margin: EdgeInsets.only(bottom: conTurnos ? 2 : 0),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: color.withValues(alpha: conTurnos ? 0.8 : 0.35)),
        ),
        child: Row(
          mainAxisAlignment: conTurnos ? MainAxisAlignment.start : MainAxisAlignment.center,
          children: <Widget>[
            Icon(
              conTurnos ? Icons.warning_amber_rounded : Icons.event_busy_outlined,
              size: conTurnos ? 12 : 14,
              color: color,
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                motivo,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(fontSize: conTurnos ? 10 : 11.5, fontWeight: FontWeight.w600, color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
