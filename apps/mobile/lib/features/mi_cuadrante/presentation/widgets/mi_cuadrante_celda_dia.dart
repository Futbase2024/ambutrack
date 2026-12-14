import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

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
    this.onTap,
  });

  final DateTime dia;
  final List<TurnoEntity> turnos;
  final bool esHoy;
  final bool pasado;
  final bool seleccionado;
  final bool mostrarHoras;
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
                  _Pildora(turno: t, atenuado: pasado, mostrarHoras: mostrarHoras),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Pildora extends StatelessWidget {
  const _Pildora({required this.turno, required this.atenuado, required this.mostrarHoras});

  final TurnoEntity turno;
  final bool atenuado;
  final bool mostrarHoras;

  @override
  Widget build(BuildContext context) {
    final Color color = atenuado ? AppColors.gray400 : MiTurnoTarjeta.colorDe(turno.tipoTurno);
    final String texto = mostrarHoras ? '${turno.horaInicio}–${turno.horaFin}' : turno.tipoTurno.nombre[0];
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
  const MiCuadranteCeldaMini({super.key, required this.dia, required this.turnos, required this.esHoy});

  final DateTime dia;
  final List<TurnoEntity> turnos;
  final bool esHoy;

  @override
  Widget build(BuildContext context) {
    final Color? color = turnos.isEmpty ? null : MiTurnoTarjeta.colorDe(turnos.first.tipoTurno);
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
