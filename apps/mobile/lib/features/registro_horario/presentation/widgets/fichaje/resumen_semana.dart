import 'dart:async';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../../../domain/services/jornadas_semana.dart';
import 'fichajes_semana_lista.dart';

/// Horas hoy / semana y lista de jornadas; recalcula cada minuto si hay una abierta
class ResumenSemana extends StatefulWidget {
  const ResumenSemana({super.key, required this.fichajes});

  final List<RegistroHorarioEntity> fichajes;

  @override
  State<ResumenSemana> createState() => _ResumenSemanaState();
}

class _ResumenSemanaState extends State<ResumenSemana> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) {
        setState(() {});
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
    final JornadasSemana semana = JornadasSemana.calcular(widget.fichajes, DateTime.now());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _Metrica(etiqueta: 'Horas hoy', valor: semana.horasHoy, color: AppColors.primary),
              const SizedBox(width: 12),
              _Metrica(etiqueta: 'Horas semana', valor: semana.horasSemana, color: AppColors.onSurface),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const TituloSeccionFichaje('Fichajes de la semana'),
        const SizedBox(height: 12),
        FichajesSemanaLista(jornadas: semana.jornadas),
      ],
    );
  }
}

/// Tarjeta con etiqueta y cifra grande
class _Metrica extends StatelessWidget {
  const _Metrica({required this.etiqueta, required this.valor, required this.color});

  final String etiqueta;
  final Duration valor;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: AppTarjeta(
        radio: 16,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(etiqueta, style: AppTextStyles.caption.copyWith(fontSize: 13, color: AppColors.onSurfaceMuted)),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                formatHorasMinutos(valor),
                maxLines: 1,
                style: AppTextStyles.headline.copyWith(
                  fontSize: 24,
                  height: 30 / 24,
                  letterSpacing: -0.3,
                  color: color,
                  fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Título de sección de la pantalla de fichaje (headline-md del diseño)
class TituloSeccionFichaje extends StatelessWidget {
  const TituloSeccionFichaje(this.texto, {super.key});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Text(
      texto,
      style: AppTextStyles.title.copyWith(height: 26 / 20, letterSpacing: -0.2, color: AppColors.onSurface),
    );
  }
}
