import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../cubit/mi_cuadrante_agenda.dart';
import '../cubit/mi_cuadrante_jornada.dart';
import 'mi_turno_tarjeta.dart';

/// Fila de un día: columna de fecha tipo calendario + turnos o "Libre"
class MiCuadranteDiaFila extends StatelessWidget {
  const MiCuadranteDiaFila({
    super.key,
    required this.dia,
    required this.hoy,
    this.fichajes = const <String, FichajeTurno>{},
    this.guardia = false,
    this.festivo,
  });

  final DiaCuadrante dia;
  final DateTime hoy;

  /// Entrada/salida reales por id de turno
  final Map<String, FichajeTurno> fichajes;

  /// Sábado, domingo o festivo: sus turnos son guardias
  final bool guardia;

  /// Nombre del festivo del día (si lo es)
  final String? festivo;

  @override
  Widget build(BuildContext context) {
    final bool esHoy = dia.fecha == hoy;
    final bool pasado = dia.fecha.isBefore(hoy);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _ColumnaFecha(fecha: dia.fecha, esHoy: esHoy, pasado: pasado, festivo: festivo != null),
          const SizedBox(width: 12),
          Expanded(
            child: dia.libre
                ? _Libre(esHoy: esHoy, motivo: dia.motivoAusencia)
                : Column(
                    children: <Widget>[
                      for (final TurnoEntity t in dia.turnos)
                        Padding(
                          padding: EdgeInsets.only(bottom: t == dia.turnos.last ? 0 : 8),
                          child: MiTurnoTarjeta(
                            turno: t,
                            atenuado: pasado,
                            fichaje: fichajes[t.id],
                            guardia: guardia,
                            festivo: festivo,
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _ColumnaFecha extends StatelessWidget {
  const _ColumnaFecha({required this.fecha, required this.esHoy, required this.pasado, required this.festivo});

  final DateTime fecha;
  final bool esHoy;
  final bool pasado;

  /// Festivo o domingo: número en rojo
  final bool festivo;

  @override
  Widget build(BuildContext context) {
    final String semana = DateFormat('EEE', 'es_ES').format(fecha).replaceAll('.', '').toUpperCase();
    final bool rojo = festivo || fecha.weekday == DateTime.sunday;
    final Color colorTexto = pasado ? AppColors.gray400 : (rojo ? AppColors.error : AppColors.onSurface);
    return SizedBox(
      width: 52,
      child: Column(
        children: <Widget>[
          const SizedBox(height: 6),
          Text(
            semana,
            style: AppTextStyles.overline.copyWith(color: esHoy ? AppColors.primary : AppColors.onSurfaceMuted),
          ),
          const SizedBox(height: 4),
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: esHoy ? AppColors.primary : Colors.transparent,
              shape: BoxShape.circle,
            ),
            child: Text(
              '${fecha.day}',
              style: AppTextStyles.titleSmall.copyWith(color: esHoy ? Colors.white : colorTexto),
            ),
          ),
        ],
      ),
    );
  }
}

class _Libre extends StatelessWidget {
  const _Libre({required this.esHoy, this.motivo});

  final bool esHoy;
  final String? motivo;

  @override
  Widget build(BuildContext context) {
    final String? m = motivo;
    if (m != null) {
      return _Ausente(motivo: m, esHoy: esHoy);
    }
    return Container(
      height: 48,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.weekend_outlined, size: 18, color: AppColors.gray400),
          const SizedBox(width: 8),
          Text(
            esHoy ? 'Hoy libras' : 'Libre',
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted),
          ),
        ],
      ),
    );
  }
}

/// Día sin turno por una ausencia: muestra el motivo (baja, vacaciones...)
class _Ausente extends StatelessWidget {
  const _Ausente({required this.motivo, required this.esHoy});

  final String motivo;
  final bool esHoy;

  static IconData iconoDe(String motivo) {
    final String m = motivo.toLowerCase();
    if (m.contains('vacacion')) {
      return Icons.beach_access_outlined;
    }
    if (m.contains('baja') || m.contains('enfermedad') || m.contains('médic') || m.contains('medic')) {
      return Icons.local_hospital_outlined;
    }
    return Icons.event_busy_outlined;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: MiTurnoTarjeta.colorAusencia.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: MiTurnoTarjeta.colorAusencia.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: <Widget>[
          Icon(iconoDe(motivo), size: 18, color: MiTurnoTarjeta.colorAusencia),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              esHoy ? 'Hoy no trabajas · $motivo' : motivo,
              style: AppTextStyles.bodySmall.copyWith(color: MiTurnoTarjeta.colorAusencia, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
