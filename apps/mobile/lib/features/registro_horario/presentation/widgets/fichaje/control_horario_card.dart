import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../../../domain/services/calculador_avisos_jornada.dart';
import '../../bloc/registro_horario_state.dart';
import '../boton_registro_circular_widget.dart';

/// Tarjeta "Control horario": fecha, reloj en vivo, botón con anillo y GPS
class ControlHorarioCard extends StatefulWidget {
  const ControlHorarioCard({
    super.key,
    required this.estadoActual,
    required this.onFichar,
    this.entrada,
    this.finPrevisto,
  });

  final EstadoFichaje estadoActual;
  final OnFichar onFichar;

  /// Entrada de la jornada en curso (anillo de progreso)
  final DateTime? entrada;

  /// Salida prevista de la jornada en curso
  final DateTime? finPrevisto;

  @override
  State<ControlHorarioCard> createState() => _ControlHorarioCardState();
}

class _ControlHorarioCardState extends State<ControlHorarioCard> {
  late final Timer _timer;
  DateTime _ahora = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _ahora = DateTime.now());
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String fecha = DateFormat("EEEE, d 'de' MMMM", 'es').format(_ahora);
    final DateTime? entrada = widget.entrada?.toLocal();
    final DateTime? fin = widget.estadoActual == EstadoFichaje.dentro ? _finVigente(widget.finPrevisto) : null;
    final bool excedida = fin != null && _ahora.isAfter(fin);

    return AppTarjeta(
      radio: 16,
      padding: const EdgeInsets.all(24),
      child: Column(
        children: <Widget>[
          Text(
            fecha[0].toUpperCase() + fecha.substring(1),
            style: AppTextStyles.caption.copyWith(fontSize: 13, color: AppColors.onSurfaceMuted),
          ),
          const SizedBox(height: 4),
          Text(
            DateFormat('HH:mm:ss').format(_ahora),
            style: AppTextStyles.headline.copyWith(
              fontSize: 24,
              height: 30 / 24,
              letterSpacing: -0.3,
              color: AppColors.onSurface,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 16),
          BotonRegistroCircularWidget(
            estadoActual: widget.estadoActual,
            onFichar: widget.onFichar,
            progreso: entrada != null && fin != null ? _progreso(entrada, fin) : null,
            colorProgreso: excedida ? AppColors.warning : AppColors.emergency,
            pie: fin != null ? _PieJornada(fin: fin, ahora: _ahora) : null,
          ),
        ],
      ),
    );
  }

  double _progreso(DateTime entrada, DateTime fin) {
    final int total = fin.difference(entrada).inSeconds;
    if (total <= 0) {
      return 1;
    }
    return (_ahora.difference(entrada).inSeconds / total).clamp(0, 1).toDouble();
  }

  /// Ignora salidas previstas de hace más de un día (jornada olvidada)
  static DateTime? _finVigente(DateTime? fin) {
    if (fin == null || DateTime.now().difference(fin) > const Duration(hours: 24)) {
      return null;
    }
    return fin.toLocal();
  }
}

/// "Salida prevista 15:00 · Quedan 5h 28m" o "+20 min fuera de horario"
class _PieJornada extends StatelessWidget {
  const _PieJornada({required this.fin, required this.ahora});

  final DateTime fin;
  final DateTime ahora;

  @override
  Widget build(BuildContext context) {
    final bool excedida = ahora.isAfter(fin);
    final String salida = 'Salida prevista ${DateFormat('HH:mm').format(fin)}';
    final String texto = excedida
        ? '$salida · +${CalculadorAvisosJornada.formatearMinutos(CalculadorAvisosJornada.minutosExceso(fin, ahora))}'
            ' fuera de horario'
        : '$salida · Quedan ${CalculadorAvisosJornada.formatearMinutos(fin.difference(ahora).inMinutes + 1)}';

    return Text(
      texto,
      textAlign: TextAlign.center,
      style: AppTextStyles.caption.copyWith(
        fontSize: 13,
        color: excedida ? AppColors.warning : AppColors.onSurfaceMuted,
        fontWeight: excedida ? FontWeight.w700 : FontWeight.w500,
      ),
    );
  }
}
