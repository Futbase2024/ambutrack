import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../../../domain/services/calendario_laboral.dart';
import 'calendario_dia_celda.dart';

/// Calendario mensual para elegir un rango de fechas, con festivos en rojo
///
/// Primer toque = inicio; segundo toque (igual o posterior) = fin;
/// un toque anterior al inicio o con el rango completo empieza de nuevo.
class CalendarioRango extends StatefulWidget {
  const CalendarioRango({
    super.key,
    required this.inicio,
    required this.fin,
    required this.calendario,
    required this.primeraFecha,
    required this.onChanged,
    this.enabled = true,
  });

  final DateTime? inicio;
  final DateTime? fin;
  final CalendarioLaboral calendario;
  final DateTime primeraFecha;
  final void Function(DateTime inicio, DateTime? fin) onChanged;
  final bool enabled;

  @override
  State<CalendarioRango> createState() => _CalendarioRangoState();
}

class _CalendarioRangoState extends State<CalendarioRango> {
  late DateTime _mes;

  DateTime get _ultimoMes => DateTime(widget.primeraFecha.year + 1, widget.primeraFecha.month);

  @override
  void initState() {
    super.initState();
    final DateTime base = widget.inicio ?? widget.primeraFecha;
    _mes = DateTime(base.year, base.month);
  }

  void _cambiarMes(int delta) => setState(() => _mes = DateTime(_mes.year, _mes.month + delta));

  void _tocar(DateTime dia) {
    final DateTime? inicio = widget.inicio;
    if (inicio == null || widget.fin != null || dia.isBefore(inicio)) {
      widget.onChanged(dia, null);
    } else {
      widget.onChanged(inicio, dia);
    }
  }

  @override
  Widget build(BuildContext context) {
    final DateTime primerMes = DateTime(widget.primeraFecha.year, widget.primeraFecha.month);
    return AppTarjeta(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
      child: Column(
        children: <Widget>[
          _CabeceraMes(
            mes: _mes,
            onAnterior: _mes.isAfter(primerMes) ? () => _cambiarMes(-1) : null,
            onSiguiente: _mes.isBefore(_ultimoMes) ? () => _cambiarMes(1) : null,
          ),
          const _DiasSemana(),
          const SizedBox(height: 4),
          _RejillaMes(
            mes: _mes,
            inicio: widget.inicio,
            fin: widget.fin,
            calendario: widget.calendario,
            primeraFecha: widget.primeraFecha,
            onTap: widget.enabled ? _tocar : null,
          ),
          const Divider(height: 20, color: AppColors.outline),
          const _Leyenda(),
        ],
      ),
    );
  }
}

class _CabeceraMes extends StatelessWidget {
  const _CabeceraMes({required this.mes, required this.onAnterior, required this.onSiguiente});

  final DateTime mes;
  final VoidCallback? onAnterior;
  final VoidCallback? onSiguiente;

  @override
  Widget build(BuildContext context) {
    final String titulo = DateFormat('MMMM yyyy', 'es').format(mes);
    return Row(
      children: <Widget>[
        IconButton(onPressed: onAnterior, tooltip: 'Mes anterior', icon: const Icon(Icons.chevron_left_rounded)),
        Expanded(
          child: Text(
            '${titulo[0].toUpperCase()}${titulo.substring(1)}',
            textAlign: TextAlign.center,
            style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface),
          ),
        ),
        IconButton(onPressed: onSiguiente, tooltip: 'Mes siguiente', icon: const Icon(Icons.chevron_right_rounded)),
      ],
    );
  }
}

class _DiasSemana extends StatelessWidget {
  const _DiasSemana();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        for (final String d in const <String>['L', 'M', 'X', 'J', 'V', 'S', 'D'])
          Expanded(
            child: Text(
              d,
              textAlign: TextAlign.center,
              style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
            ),
          ),
      ],
    );
  }
}

/// Rejilla de 7 columnas del mes; huecos antes del día 1
class _RejillaMes extends StatelessWidget {
  const _RejillaMes({
    required this.mes,
    required this.inicio,
    required this.fin,
    required this.calendario,
    required this.primeraFecha,
    required this.onTap,
  });

  final DateTime mes;
  final DateTime? inicio;
  final DateTime? fin;
  final CalendarioLaboral calendario;
  final DateTime primeraFecha;
  final ValueChanged<DateTime>? onTap;

  @override
  Widget build(BuildContext context) {
    final int huecos = DateTime(mes.year, mes.month).weekday - 1;
    final int diasMes = DateUtils.getDaysInMonth(mes.year, mes.month);
    final int celdas = ((huecos + diasMes) / 7).ceil() * 7;
    return Column(
      children: <Widget>[
        for (int fila = 0; fila < celdas ~/ 7; fila++)
          Row(
            children: <Widget>[
              for (int col = 0; col < 7; col++)
                Expanded(
                  child: _CeldaMes(numero: fila * 7 + col - huecos + 1, diasMes: diasMes, rejilla: this),
                ),
            ],
          ),
      ],
    );
  }
}

/// Celda de la rejilla: hueco vacío o día del mes
class _CeldaMes extends StatelessWidget {
  const _CeldaMes({required this.numero, required this.diasMes, required this.rejilla});

  final int numero;
  final int diasMes;
  final _RejillaMes rejilla;

  @override
  Widget build(BuildContext context) {
    if (numero < 1 || numero > diasMes) return const SizedBox(height: 44);
    final DateTime dia = DateTime(rejilla.mes.year, rejilla.mes.month, numero);
    final DateTime? i = rejilla.inicio;
    final DateTime? f = rejilla.fin;
    final bool extremo = (i != null && DateUtils.isSameDay(dia, i)) || (f != null && DateUtils.isSameDay(dia, f));
    final bool dentro = i != null && f != null && dia.isAfter(i) && dia.isBefore(f);
    final bool habilitado = !dia.isBefore(DateUtils.dateOnly(rejilla.primeraFecha));
    final ValueChanged<DateTime>? tap = rejilla.onTap;
    return CalendarioDiaCelda(
      dia: dia,
      extremo: extremo,
      dentroRango: dentro,
      festivo: rejilla.calendario.esFestivo(dia),
      habilitado: habilitado,
      onTap: habilitado && tap != null ? () => tap(dia) : null,
    );
  }
}

class _Leyenda extends StatelessWidget {
  const _Leyenda();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: <Widget>[
        SizedBox(width: 8),
        _ItemLeyenda(color: AppColors.primary, texto: 'Seleccionado'),
        SizedBox(width: 16),
        _ItemLeyenda(color: AppColors.error, texto: 'Festivo'),
      ],
    );
  }
}

class _ItemLeyenda extends StatelessWidget {
  const _ItemLeyenda({required this.color, required this.texto});

  final Color color;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(texto, style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
      ],
    );
  }
}
