import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recurso_turno.dart';
import 'package:flutter/material.dart';

/// Badge con la situación real del conductor (fichaje) en su turno
class PresenciaBadge extends StatelessWidget {
  const PresenciaBadge({required this.presencia, super.key});

  final PresenciaTurno presencia;

  static String _hhmm(DateTime? d) =>
      d == null ? '--:--' : '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  (String, String, Color, IconData) get _datos => switch (presencia.estado) {
    EstadoPresencia.enTurno => (
      'En turno · ${_hhmm(presencia.hora)}',
      'Fichó la entrada a las ${_hhmm(presencia.hora)}',
      AppColors.success,
      Icons.check_circle,
    ),
    EstadoPresencia.pendienteValidar => (
      'Pendiente de validar',
      'Inició turno a las ${_hhmm(presencia.hora)}; falta validar el inicio',
      AppColors.warning,
      Icons.hourglass_top,
    ),
    EstadoPresencia.rechazado => (
      'Inicio rechazado',
      'Se rechazó su inicio de turno de las ${_hhmm(presencia.hora)}',
      AppColors.error,
      Icons.block,
    ),
    EstadoPresencia.sinFichar => (
      'Sin fichar',
      presencia.hora == null ? 'Aún no ha fichado' : 'Su turno empieza a las ${_hhmm(presencia.hora)}',
      AppColors.gray500,
      Icons.schedule,
    ),
    EstadoPresencia.retraso => (
      'Retraso · ${presencia.minutosRetraso ?? 0} min',
      'Su turno ya ha empezado y no ha fichado la entrada',
      AppColors.error,
      Icons.warning_amber_rounded,
    ),
    EstadoPresencia.noFicho => (
      'No fichó',
      'El turno ha terminado sin fichaje de entrada',
      AppColors.error,
      Icons.person_off_outlined,
    ),
    EstadoPresencia.terminado => (
      'Turno terminado · ${_hhmm(presencia.hora)}',
      'Fichó la salida a las ${_hhmm(presencia.hora)}',
      AppColors.gray700,
      Icons.logout,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final (String texto, String ayuda, Color color, IconData icono) = _datos;
    return Tooltip(
      message: ayuda,
      child: Align(
        alignment: Alignment.centerLeft,
        child: IntrinsicWidth(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(icono, size: 13, color: color),
                const SizedBox(width: 4),
                Text(
                  texto,
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: color),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Aviso: ha salido con un vehículo distinto al del cuadrante
class VehiculoCambiadoAviso extends StatelessWidget {
  const VehiculoCambiadoAviso({required this.matriculaReal, super.key});

  final String? matriculaReal;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'El vehículo con el que ha iniciado turno no es el planificado',
      child: Row(
        children: <Widget>[
          const Icon(Icons.swap_horiz, size: 14, color: AppColors.warning),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              'Ha salido con ${matriculaReal ?? 'otro vehículo'}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.warning),
            ),
          ),
        ],
      ),
    );
  }
}
