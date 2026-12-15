import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../cubit/mi_cuadrante_agenda.dart';
import 'mi_turno_tarjeta.dart';

/// Cabecera destacada: turno en curso o próximo turno, con cuenta atrás
class MiCuadranteResumen extends StatelessWidget {
  const MiCuadranteResumen({super.key, required this.turno, required this.ahora, this.esDiaDeGuardia});

  final TurnoEntity? turno;
  final DateTime ahora;

  /// Sábado, domingo o festivo: el próximo turno se anuncia como guardia
  final bool Function(DateTime dia)? esDiaDeGuardia;

  @override
  Widget build(BuildContext context) {
    final TurnoEntity? t = turno;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[AppColors.primary, AppColors.primaryDark],
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(color: AppColors.primary.withValues(alpha: 0.25), blurRadius: 16, offset: const Offset(0, 6)),
        ],
      ),
      child: t == null
          ? const _SinProximo()
          : _Proximo(
              turno: t,
              ahora: ahora,
              guardia: esDiaDeGuardia?.call(soloDia(t.inicioReal)) ?? false,
            ),
    );
  }
}

class _Proximo extends StatelessWidget {
  const _Proximo({required this.turno, required this.ahora, required this.guardia});

  final TurnoEntity turno;
  final DateTime ahora;
  final bool guardia;

  @override
  Widget build(BuildContext context) {
    final bool enCurso = !turno.inicioReal.isAfter(ahora);
    final String cuando = enCurso
        ? 'Termina en ${formatoDuracion(turno.finReal.difference(ahora))}'
        : 'Empieza ${_cuentaAtras(turno.inicioReal.difference(ahora))}';
    return Row(
      children: <Widget>[
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), shape: BoxShape.circle),
          child: Icon(MiTurnoTarjeta.iconoTurno(turno, guardia: guardia), color: Colors.white, size: 26),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                enCurso ? 'TURNO EN CURSO' : 'PRÓXIMO TURNO',
                style: AppTextStyles.overline.copyWith(color: Colors.white.withValues(alpha: 0.8)),
              ),
              const SizedBox(height: 4),
              Text(
                '${_dia(turno.inicioReal)} · ${turno.horaInicio} – ${turno.horaFin}',
                style: AppTextStyles.titleSmall.copyWith(color: Colors.white),
              ),
              const SizedBox(height: 2),
              Text(
                '${MiTurnoTarjeta.nombreTurno(turno, guardia: guardia)} · $cuando',
                style: AppTextStyles.bodySmall.copyWith(color: Colors.white.withValues(alpha: 0.85)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _dia(DateTime inicio) {
    final DateTime hoy = soloDia(ahora);
    final int dias = soloDia(inicio).difference(hoy).inDays;
    if (dias == 0) {
      return 'Hoy';
    }
    if (dias == 1) {
      return 'Mañana';
    }
    final String f = DateFormat("EEEE d 'de' MMM", 'es_ES').format(inicio).replaceAll('.', '');
    return '${f[0].toUpperCase()}${f.substring(1)}';
  }

  static String _cuentaAtras(Duration d) {
    if (d.inHours >= 48) {
      return 'en ${d.inDays} días';
    }
    return 'en ${formatoDuracion(Duration(minutes: d.inMinutes < 1 ? 1 : d.inMinutes))}';
  }
}

class _SinProximo extends StatelessWidget {
  const _SinProximo();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        const Icon(Icons.event_available_outlined, color: Colors.white, size: 28),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            'No tienes más turnos planificados en las próximas semanas.',
            style: AppTextStyles.body.copyWith(color: Colors.white),
          ),
        ),
      ],
    );
  }
}
