import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/domain/calendario_laboral.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/widgets/calendario_estilo.dart';
import 'package:ambutrack_web/features/personal/control_horario/domain/jornada_entities.dart';
import 'package:material_ui/material_ui.dart';

/// Celda de un día en la vista mensual: turno u ocupación, horario y horas fichadas
class CalendarioDiaCelda extends StatelessWidget {
  const CalendarioDiaCelda({required this.dia, required this.hoy, super.key});

  final DiaLaboral dia;
  final DateTime hoy;

  /// Por debajo de este tamaño la celda pasa a modo compacto
  static const double anchoMinimo = 90;
  static const double altoMinimo = 76;

  @override
  Widget build(BuildContext context) {
    final Color color = CalendarioEstilo.color(dia);
    final bool esHoy = dia.fecha == hoy;
    final bool libre = dia.tipo == TipoDiaLaboral.libre;
    return Tooltip(
      message: _tooltip(),
      waitDuration: const Duration(milliseconds: 400),
      child: Container(
        margin: const EdgeInsets.all(2),
        padding: const EdgeInsets.fromLTRB(6, 4, 6, 4),
        decoration: BoxDecoration(
          color: libre ? Colors.white : color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: esHoy ? AppColors.primary : AppColors.gray200, width: esHoy ? 2 : 1),
        ),
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints c) {
            // Celda estrecha o baja: solo número y una etiqueta corta (el detalle va en el tooltip)
            final bool compacta = c.maxWidth < anchoMinimo || c.maxHeight < altoMinimo;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _CabeceraDia(dia: dia, hoy: hoy, compacta: compacta),
                const SizedBox(height: 2),
                _Ocupacion(dia: dia, color: color, compacta: compacta),
                if (!compacta && dia.conTurno) _TextoPequeno(CalendarioEstilo.horario(dia)),
                if (!compacta) const Spacer(),
                if (!compacta && dia.conFichajes) _TextoPequeno('Fichado ${CalendarioEstilo.horas(dia.fichado)}'),
              ],
            );
          },
        ),
      ),
    );
  }

  String _tooltip() {
    final List<String> lineas = <String>[
      '${dia.fecha.day} de ${CalendarioEstilo.meses[dia.fecha.month - 1].toLowerCase()}',
      if (dia.esFestivo) 'Festivo: ${dia.festivo}',
      CalendarioEstilo.etiqueta(dia),
      if (dia.conTurno) 'Horario: ${CalendarioEstilo.horario(dia)}',
      if (dia.planificado > Duration.zero) 'Planificado: ${CalendarioEstilo.horas(dia.planificado)}',
      if (dia.conFichajes) 'Fichado: ${CalendarioEstilo.horas(dia.fichado)}',
      for (final IncidenciaJornada i in dia.pendientes) '⚠ ${i.texto}',
    ];
    return lineas.join('\n');
  }
}

class _CabeceraDia extends StatelessWidget {
  const _CabeceraDia({required this.dia, required this.hoy, required this.compacta});

  final DiaLaboral dia;
  final DateTime hoy;
  final bool compacta;

  @override
  Widget build(BuildContext context) {
    final EstadoFichajeDia? fichaje = CalendarioEstilo.estadoFichaje(dia, hoy);
    final bool rojo = dia.esFestivo || dia.fecha.weekday == DateTime.sunday;
    return Row(
      children: <Widget>[
        Text(
          '${dia.fecha.day}',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: rojo ? CalendarioEstilo.colorFestivo : AppColors.gray800,
          ),
        ),
        if (dia.esFestivo && !compacta) ...<Widget>[
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              dia.festivo!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 10, color: CalendarioEstilo.colorFestivo),
            ),
          ),
        ] else
          const Spacer(),
        if (fichaje != null) Icon(fichaje.icono, size: 14, color: fichaje.color),
      ],
    );
  }
}

/// Franja de color con el turno, la ausencia o "Libre"
class _Ocupacion extends StatelessWidget {
  const _Ocupacion({required this.dia, required this.color, required this.compacta});

  final DiaLaboral dia;
  final Color color;
  final bool compacta;

  @override
  Widget build(BuildContext context) {
    if (dia.tipo == TipoDiaLaboral.libre) {
      return compacta ? const SizedBox.shrink() : const _TextoPequeno('Libre');
    }
    final String texto = CalendarioEstilo.etiqueta(dia);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(4),
        border: Border(left: BorderSide(color: color, width: 3)),
      ),
      child: Text(
        compacta && texto.length > 3 ? texto.substring(0, 3) : texto,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color),
      ),
    );
  }
}

class _TextoPequeno extends StatelessWidget {
  const _TextoPequeno(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Text(
        texto,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 10.5, color: AppColors.gray600),
      ),
    );
  }
}
