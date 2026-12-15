import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../domain/services/calculador_avisos_jornada.dart';

/// Entrada, salida prevista y duración del turno, con aviso de exceso.
///
/// Si [onCambiarFin] es null la salida es de solo lectura.
class HorarioTurnoCard extends StatelessWidget {
  const HorarioTurnoCard({
    required this.horaInicio,
    required this.horaFin,
    this.onCambiarFin,
    this.nota,
    super.key,
  });

  final String horaInicio;
  final String horaFin;
  final ValueChanged<String>? onCambiarFin;

  /// Texto de aviso bajo las horas (ej: salida distinta a la del cuadrante)
  final String? nota;

  Future<void> _elegirHora(BuildContext context) async {
    final TimeOfDay? hora = await showTimePicker(
      context: context,
      initialTime: _parse(horaFin),
      helpText: 'Hora de salida',
      builder: (BuildContext ctx, Widget? child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (hora != null) {
      onCambiarFin?.call(_formatear(hora));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        border: Border.all(color: AppColors.gray200),
      ),
      child: Column(
        children: <Widget>[
          _FilaHora(icono: Icons.login_rounded, etiqueta: 'Entrada', valor: _corta(horaInicio)),
          _FilaHora(
            icono: Icons.logout_rounded,
            etiqueta: 'Salida',
            valor: _corta(horaFin),
            accion: onCambiarFin == null
                ? null
                : TextButton(onPressed: () => _elegirHora(context), child: const Text('Cambiar')),
          ),
          _FilaHora(icono: Icons.timelapse_rounded, etiqueta: 'Duración', valor: _duracion),
          if (nota != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
              ),
              child: Text(nota!, style: const TextStyle(fontSize: 12, color: AppColors.gray800, height: 1.4)),
            ),
          const SizedBox(height: 8),
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(Icons.notifications_active_outlined, size: 18, color: AppColors.primary),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Te avisaremos al llegar la hora de salida y cada pocos minutos si sigues con la jornada abierta.',
                  style: TextStyle(fontSize: 12, color: AppColors.gray600, height: 1.4),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String get _duracion {
    final TimeOfDay ini = _parse(horaInicio);
    final TimeOfDay fin = _parse(horaFin);
    int minutos = (fin.hour * 60 + fin.minute) - (ini.hour * 60 + ini.minute);
    if (minutos <= 0) {
      minutos += 24 * 60;
    }
    return CalculadorAvisosJornada.formatearMinutos(minutos);
  }

  static String _corta(String hora) => hora.length >= 5 ? hora.substring(0, 5) : hora;

  static TimeOfDay _parse(String hora) {
    final List<String> partes = hora.split(':');
    return TimeOfDay(
      hour: partes.isNotEmpty ? int.tryParse(partes[0]) ?? 0 : 0,
      minute: partes.length > 1 ? int.tryParse(partes[1]) ?? 0 : 0,
    );
  }

  static String _formatear(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
}

class _FilaHora extends StatelessWidget {
  const _FilaHora({required this.icono, required this.etiqueta, required this.valor, this.accion});

  final IconData icono;
  final String etiqueta;
  final String valor;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: Row(
        children: <Widget>[
          Icon(icono, size: 20, color: AppColors.primary),
          const SizedBox(width: 10),
          Text(etiqueta, style: const TextStyle(fontSize: 14, color: AppColors.gray600)),
          const Spacer(),
          Text(valor, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.gray900)),
          ?accion,
        ],
      ),
    );
  }
}
