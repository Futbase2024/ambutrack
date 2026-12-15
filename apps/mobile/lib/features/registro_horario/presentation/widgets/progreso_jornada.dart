import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/services/calculador_avisos_jornada.dart';

/// Barra de progreso de la jornada hasta la hora de salida prevista.
///
/// Dentro del horario: "Quedan X". Pasada la salida: "+X fuera de horario" en naranja.
class ProgresoJornada extends StatelessWidget {
  const ProgresoJornada({required this.entrada, required this.finPrevisto, required this.ahora, super.key});

  final DateTime entrada;
  final DateTime finPrevisto;
  final DateTime ahora;

  /// Jornada pasada de la hora de salida
  static bool excedida(DateTime finPrevisto, DateTime ahora) => ahora.isAfter(finPrevisto);

  @override
  Widget build(BuildContext context) {
    final DateTime fin = finPrevisto.toLocal();
    final bool fuera = excedida(fin, ahora);
    final int total = fin.difference(entrada).inSeconds;
    final double progreso = total <= 0 ? 1 : (ahora.difference(entrada).inSeconds / total).clamp(0, 1).toDouble();
    final String detalle = fuera
        ? '+${CalculadorAvisosJornada.formatearMinutos(CalculadorAvisosJornada.minutosExceso(fin, ahora))} '
            'fuera de horario'
        : 'Quedan ${CalculadorAvisosJornada.formatearMinutos(fin.difference(ahora).inMinutes + 1)}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Text(
              'Salida prevista ${DateFormat('HH:mm').format(fin)}',
              style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.75)),
            ),
            const Spacer(),
            _Detalle(texto: detalle, fuera: fuera),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: progreso,
            minHeight: 8,
            backgroundColor: Colors.white.withValues(alpha: 0.2),
            valueColor: AlwaysStoppedAnimation<Color>(fuera ? AppColors.warning : AppColors.success),
          ),
        ),
      ],
    );
  }
}

class _Detalle extends StatelessWidget {
  const _Detalle({required this.texto, required this.fuera});

  final String texto;
  final bool fuera;

  @override
  Widget build(BuildContext context) {
    if (!fuera) {
      return Text(texto, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white));
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: AppColors.warning, borderRadius: BorderRadius.circular(12)),
      child: Text(texto, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
    );
  }
}
