import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import 'mi_turno_tarjeta.dart';

/// Celda del calendario mensual: número del día y una píldora por turno
class MiCuadranteCeldaDia extends StatelessWidget {
  const MiCuadranteCeldaDia({
    super.key,
    required this.dia,
    required this.turnos,
    required this.esHoy,
    required this.pasado,
    required this.seleccionado,
    required this.mostrarHoras,
    this.motivo,
    this.guardia = false,
    this.onTap,
  });

  final DateTime dia;
  final List<TurnoEntity> turnos;
  final bool esHoy;
  final bool pasado;
  final bool seleccionado;
  final bool mostrarHoras;

  /// Motivo de ausencia si el día no se trabaja (baja, vacaciones...)
  final String? motivo;

  /// Sábado, domingo o festivo: sus turnos se muestran como guardia
  final bool guardia;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(2),
      child: Material(
        color: seleccionado ? AppColors.primarySurface : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: seleccionado ? AppColors.primary : Colors.transparent, width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 70,
            child: Column(
              children: <Widget>[
                const SizedBox(height: 4),
                Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: esHoy ? AppColors.primary : Colors.transparent,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${dia.day}',
                    style: AppTextStyles.bodySmall.copyWith(
                      fontWeight: FontWeight.w700,
                      color: esHoy ? Colors.white : (pasado ? AppColors.gray400 : AppColors.onSurface),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                for (final TurnoEntity t in turnos.take(2))
                  _Pildora(
                    texto: mostrarHoras ? '${t.horaInicio}–${t.horaFin}' : (guardia ? 'G' : t.tipoTurno.nombre[0]),
                    color: pasado ? AppColors.gray400 : MiTurnoTarjeta.colorTurno(t, guardia: guardia),
                  ),
                if (motivo case final String m)
                  _Pildora(
                    texto: mostrarHoras ? m : m[0].toUpperCase(),
                    color: MiTurnoTarjeta.colorAusencia,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Pildora extends StatelessWidget {
  const _Pildora({required this.texto, required this.color});

  final String texto;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 2, left: 3, right: 3),
      padding: const EdgeInsets.symmetric(vertical: 1),
      width: double.infinity,
      decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(4)),
      child: Text(
        texto,
        textAlign: TextAlign.center,
        maxLines: 1,
        overflow: TextOverflow.clip,
        style: AppTextStyles.caption.copyWith(fontSize: 10, color: color, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// Celda de la vista anual: número sobre fondo del color del turno
class MiCuadranteCeldaMini extends StatelessWidget {
  const MiCuadranteCeldaMini({
    super.key,
    required this.dia,
    required this.turnos,
    required this.esHoy,
    this.ausente = false,
    this.guardia = false,
  });

  final DateTime dia;
  final List<TurnoEntity> turnos;
  final bool esHoy;

  /// Día sin trabajar por ausencia (baja, vacaciones...)
  final bool ausente;

  /// Sábado, domingo o festivo: sus turnos se pintan como guardia
  final bool guardia;

  @override
  Widget build(BuildContext context) {
    final Color? color = turnos.isNotEmpty
        ? MiTurnoTarjeta.colorTurno(turnos.first, guardia: guardia)
        : (ausente ? MiTurnoTarjeta.colorAusencia : null);
    return Container(
      height: 18,
      margin: const EdgeInsets.all(1),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color?.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(4),
        border: esHoy ? Border.all(color: AppColors.primaryDark, width: 1.5) : null,
      ),
      child: Text(
        '${dia.day}',
        style: TextStyle(
          fontSize: 9,
          fontWeight: color == null ? FontWeight.w500 : FontWeight.w700,
          color: color == null ? AppColors.gray600 : Colors.white,
        ),
      ),
    );
  }
}
