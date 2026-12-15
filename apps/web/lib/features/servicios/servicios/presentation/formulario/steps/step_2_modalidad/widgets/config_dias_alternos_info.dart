import 'package:material_ui/material_ui.dart';

import '../../../../../../../../core/theme/app_colors.dart';
import '../../../../../../../../core/theme/app_sizes.dart';
import '../../../../../../utils/recurrence_utils.dart';

/// Paso 2 para **días alternos**: día sí, día no desde la fecha de inicio.
///
/// No hay días que elegir: la BD genera un traslado cada [intervaloDias] días
/// a partir de la fecha de inicio, a la hora del paso 1, con o sin vuelta
/// según el motivo. Se muestra una vista previa de las próximas fechas.
class ConfigDiasAlternosInfo extends StatelessWidget {
  const ConfigDiasAlternosInfo({
    required this.fechaInicio,
    required this.horaEnCentro,
    required this.conVuelta,
    required this.tiempoEspera,
    this.fechaFin,
    this.intervaloDias = 2,
    super.key,
  });

  final DateTime? fechaInicio;
  final DateTime? fechaFin;
  final TimeOfDay? horaEnCentro;
  final bool conVuelta;
  final int tiempoEspera;
  final int intervaloDias;

  /// Número de fechas que se muestran en la vista previa.
  static const int numFechasPrevia = 6;

  @override
  Widget build(BuildContext context) {
    final List<DateTime> proximas = fechaInicio == null
        ? <DateTime>[]
        : RecurrenceUtils.generarFechasDiasAlternos(
            fechaInicio: fechaInicio!,
            fechaFin: fechaFin,
            intervaloDias: intervaloDias,
            maxDias: numFechasPrevia,
          );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSizes.paddingLarge),
      decoration: BoxDecoration(
        color: AppColors.success.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
        border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const _Titulo(),
          const SizedBox(height: AppSizes.spacing),
          _LineaDato(
            icono: Icons.schedule,
            texto: horaEnCentro == null
                ? 'Hora de ida: indícala en el paso 1 (hora en centro)'
                : 'Hora de ida: ${formatearHora(horaEnCentro!)}',
            aviso: horaEnCentro == null,
          ),
          _LineaDato(
            icono: conVuelta ? Icons.u_turn_left : Icons.arrow_forward,
            texto: conVuelta
                ? 'Con vuelta (${formatearHora(_horaVuelta)}, tras $tiempoEspera min de espera)'
                : 'Solo ida',
          ),
          const SizedBox(height: AppSizes.spacing),
          _VistaPrevia(fechas: proximas),
        ],
      ),
    );
  }

  TimeOfDay get _horaVuelta {
    final TimeOfDay hora = horaEnCentro ?? const TimeOfDay(hour: 0, minute: 0);
    final int total = hora.hour * 60 + hora.minute + tiempoEspera;
    return TimeOfDay(hour: (total ~/ 60) % 24, minute: total % 60);
  }
}

/// "09:05"
String formatearHora(TimeOfDay hora) =>
    '${hora.hour.toString().padLeft(2, '0')}:${hora.minute.toString().padLeft(2, '0')}';

/// "lun 1 dic"
String formatearFechaCorta(DateTime fecha) {
  const List<String> dias = <String>['lun', 'mar', 'mié', 'jue', 'vie', 'sáb', 'dom'];
  const List<String> meses = <String>[
    'ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic', //
  ];
  return '${dias[fecha.weekday - 1]} ${fecha.day} ${meses[fecha.month - 1]}';
}

class _Titulo extends StatelessWidget {
  const _Titulo();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: <Widget>[
        Icon(Icons.repeat, size: 20, color: AppColors.success),
        SizedBox(width: AppSizes.spacingSmall),
        Expanded(
          child: Text(
            'Día sí, día no a partir de la fecha de inicio',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.success),
          ),
        ),
      ],
    );
  }
}

class _LineaDato extends StatelessWidget {
  const _LineaDato({required this.icono, required this.texto, this.aviso = false});

  final IconData icono;
  final String texto;
  final bool aviso;

  @override
  Widget build(BuildContext context) {
    final Color color = aviso ? AppColors.warning : AppColors.textSecondaryLight;
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: <Widget>[
          Icon(icono, size: 16, color: color),
          const SizedBox(width: AppSizes.spacingSmall),
          Expanded(child: Text(texto, style: TextStyle(fontSize: 13, color: color))),
        ],
      ),
    );
  }
}

class _VistaPrevia extends StatelessWidget {
  const _VistaPrevia({required this.fechas});

  final List<DateTime> fechas;

  @override
  Widget build(BuildContext context) {
    if (fechas.isEmpty) {
      return const Text(
        'Selecciona la fecha de inicio en el paso 1 para ver los próximos traslados.',
        style: TextStyle(fontSize: 12.5, color: AppColors.warning),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Text(
          'Próximos traslados',
          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textPrimaryLight),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: <Widget>[
            for (final DateTime fecha in fechas) _ChipFecha(texto: formatearFechaCorta(fecha)),
            if (fechas.length == ConfigDiasAlternosInfo.numFechasPrevia)
              const _ChipFecha(texto: '…'),
          ],
        ),
      ],
    );
  }
}

class _ChipFecha extends StatelessWidget {
  const _ChipFecha({required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.success.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
      ),
      child: Text(
        texto,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.success),
      ),
    );
  }
}
