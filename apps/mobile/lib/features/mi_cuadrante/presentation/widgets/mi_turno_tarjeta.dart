import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../cubit/mi_cuadrante_agenda.dart';
import '../cubit/mi_cuadrante_jornada.dart';
import 'mi_turno_horas_reales.dart';

/// Tarjeta de un turno: franja de color, tipo, horario, duración y notas
class MiTurnoTarjeta extends StatelessWidget {
  const MiTurnoTarjeta({
    super.key,
    required this.turno,
    this.atenuado = false,
    this.fichaje,
    this.sinFichaje = false,
    this.guardia = false,
    this.festivo,
  });

  final TurnoEntity turno;
  final bool atenuado;

  /// Turno ya terminado sin ningún fichaje
  final bool sinFichaje;

  /// Turno en sábado, domingo o festivo: se muestra como guardia
  final bool guardia;

  /// Nombre del festivo del día (si lo es)
  final String? festivo;

  /// Entrada/salida reales fichadas (null = sin fichajes)
  final FichajeTurno? fichaje;

  /// Color de los días sin trabajar por ausencia (bajas, permisos, vacaciones)
  static const Color colorAusencia = AppColors.info;

  static Color colorDe(TipoTurno tipo) => switch (tipo) {
        TipoTurno.manana => AppColors.success,
        TipoTurno.tarde => AppColors.warning,
        TipoTurno.noche => AppColors.primary,
        TipoTurno.personalizado => AppColors.gray500,
      };

  /// Color del turno teniendo en cuenta si es guardia
  static Color colorTurno(TurnoEntity t, {required bool guardia}) =>
      guardia ? AppColors.turnoGuardia : colorDe(t.tipoTurno);

  static IconData iconoTurno(TurnoEntity t, {required bool guardia}) =>
      guardia ? Icons.shield_outlined : iconoDe(t.tipoTurno);

  /// "Guardia", "Guardia · Año Nuevo" o el tipo de turno ("Mañana"...)
  static String nombreTurno(TurnoEntity t, {required bool guardia, String? festivo}) {
    if (!guardia) {
      return t.tipoTurno.nombre;
    }
    return festivo == null ? 'Guardia' : 'Guardia · $festivo';
  }

  static IconData iconoDe(TipoTurno tipo) => switch (tipo) {
        TipoTurno.manana => Icons.wb_sunny_outlined,
        TipoTurno.tarde => Icons.wb_twilight_outlined,
        TipoTurno.noche => Icons.nightlight_outlined,
        TipoTurno.personalizado => Icons.schedule_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final Color color = atenuado ? AppColors.gray400 : colorTurno(turno, guardia: guardia);
    return Opacity(
      opacity: atenuado ? 0.7 : 1,
      child: AppTarjeta(
        padding: EdgeInsets.zero,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Container(width: 4, color: color),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  child: _Detalle(
                    turno: turno,
                    color: color,
                    fichaje: fichaje,
                    sinFichaje: sinFichaje,
                    icono: iconoTurno(turno, guardia: guardia),
                    nombre: nombreTurno(turno, guardia: guardia, festivo: festivo),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Detalle extends StatelessWidget {
  const _Detalle({
    required this.turno,
    required this.color,
    required this.icono,
    required this.nombre,
    this.fichaje,
    this.sinFichaje = false,
  });

  final TurnoEntity turno;
  final Color color;
  final IconData icono;
  final String nombre;
  final FichajeTurno? fichaje;
  final bool sinFichaje;

  @override
  Widget build(BuildContext context) {
    final String? observaciones = turno.observaciones?.trim();
    final bool cruzaDia = turno.finReal.day != turno.inicioReal.day;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Icon(icono, size: 18, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                nombre,
                style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface),
              ),
            ),
            _ChipDuracion(texto: formatoDuracion(duracionTurno(turno)), color: color),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: <Widget>[
            const Icon(Icons.schedule, size: 16, color: AppColors.onSurfaceMuted),
            const SizedBox(width: 6),
            Text(
              '${turno.horaInicio} – ${turno.horaFin}${cruzaDia ? '  (+1 día)' : ''}',
              style: AppTextStyles.body.copyWith(
                color: AppColors.gray700,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        if (fichaje case final FichajeTurno f) ...<Widget>[
          const SizedBox(height: 6),
          MiTurnoHorasReales(fichaje: f, finPrevisto: turno.finReal),
        ] else if (sinFichaje) ...<Widget>[
          const SizedBox(height: 6),
          const MiTurnoSinFichaje(),
        ],
        if (turno.pendienteValidacion) ...<Widget>[
          const SizedBox(height: 8),
          const _AvisoPendiente(),
        ],
        if (observaciones != null && observaciones.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8),
          Text(
            observaciones,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
          ),
        ],
      ],
    );
  }
}

class _ChipDuracion extends StatelessWidget {
  const _ChipDuracion({required this.texto, required this.color});

  final String texto;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(texto, style: AppTextStyles.caption.copyWith(color: color, fontWeight: FontWeight.w700)),
    );
  }
}

class _AvisoPendiente extends StatelessWidget {
  const _AvisoPendiente();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        const Icon(Icons.hourglass_top_rounded, size: 14, color: AppColors.warning),
        const SizedBox(width: 4),
        Text(
          'Pendiente de validar por coordinación',
          style: AppTextStyles.caption.copyWith(color: AppColors.warning, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
