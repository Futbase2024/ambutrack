import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../domain/services/calculador_avisos_jornada.dart';

/// Motivo del exceso de jornada al finalizar fuera de horario
///
/// "Olvidé fichar" pide la hora real de salida; "Otro" pide una explicación.
class MotivoExcesoCampos extends StatelessWidget {
  const MotivoExcesoCampos({
    required this.finPrevisto,
    required this.minutosExceso,
    required this.motivo,
    required this.onMotivo,
    required this.detalleController,
    required this.onElegirHora,
    this.horaSalida,
    this.error,
    super.key,
  });

  final DateTime finPrevisto;
  final int minutosExceso;
  final MotivoExcesoJornada? motivo;
  final ValueChanged<MotivoExcesoJornada> onMotivo;
  final TextEditingController detalleController;
  final DateTime? horaSalida;
  final VoidCallback onElegirHora;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final String fin = DateFormat('HH:mm').format(finPrevisto.toLocal());
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(Icons.timer_outlined, color: AppColors.warning, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Salida prevista $fin · +${CalculadorAvisosJornada.formatearMinutos(minutosExceso)}',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.gray900),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            '¿Por qué sales más tarde?',
            style: TextStyle(fontSize: 13, color: AppColors.gray700),
          ),
          const SizedBox(height: 6),
          ...MotivoExcesoJornada.values.map(
            (MotivoExcesoJornada m) => _OpcionMotivo(motivo: m, seleccionado: m == motivo, onTap: () => onMotivo(m)),
          ),
          if (motivo == MotivoExcesoJornada.olvidoFichar) _HoraSalida(hora: horaSalida, onElegir: onElegirHora),
          if (motivo == MotivoExcesoJornada.otro)
            TextField(
              controller: detalleController,
              maxLines: 2,
              textInputAction: TextInputAction.newline,
              decoration: const InputDecoration(labelText: 'Explica el motivo', isDense: true),
            ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(error!, style: const TextStyle(fontSize: 12, color: AppColors.error)),
            ),
        ],
      ),
    );
  }
}

class _OpcionMotivo extends StatelessWidget {
  const _OpcionMotivo({required this.motivo, required this.seleccionado, required this.onTap});

  final MotivoExcesoJornada motivo;
  final bool seleccionado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: <Widget>[
            Icon(
              seleccionado ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              size: 20,
              color: seleccionado ? AppColors.warning : AppColors.gray400,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                motivo.label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: seleccionado ? FontWeight.w600 : FontWeight.w400,
                  color: AppColors.gray900,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HoraSalida extends StatelessWidget {
  const _HoraSalida({required this.hora, required this.onElegir});

  final DateTime? hora;
  final VoidCallback onElegir;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 30),
      child: Row(
        children: <Widget>[
          Text(
            hora == null ? 'Hora real de salida: sin indicar' : 'Hora real de salida: ${DateFormat('HH:mm').format(hora!)}',
            style: const TextStyle(fontSize: 13, color: AppColors.gray800),
          ),
          const Spacer(),
          TextButton(onPressed: onElegir, child: Text(hora == null ? 'Indicar' : 'Cambiar')),
        ],
      ),
    );
  }
}
