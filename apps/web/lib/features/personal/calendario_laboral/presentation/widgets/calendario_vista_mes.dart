import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/domain/calendario_laboral.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/widgets/calendario_dia_interactiva.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/widgets/calendario_estilo.dart';
import 'package:material_ui/material_ui.dart';

/// Rejilla mensual lunes-domingo con una celda por día.
///
/// Con altura acotada llena el espacio; dentro de un scroll (pantalla estrecha)
/// usa [altoSemana] por fila.
class CalendarioVistaMes extends StatelessWidget {
  const CalendarioVistaMes({required this.dias, required this.hoy, super.key});

  /// Días del mes en orden (1..n)
  final List<DiaLaboral> dias;
  final DateTime hoy;

  /// Alto de una semana cuando la vista va dentro de un scroll
  static const double altoSemana = 96;

  @override
  Widget build(BuildContext context) {
    final int hueco = dias.first.fecha.weekday - 1;
    final int semanas = ((hueco + dias.length) / 7).ceil();
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) {
        final Widget rejilla = _Rejilla(dias: dias, hoy: hoy, hueco: hueco, semanas: semanas);
        return c.hasBoundedHeight ? rejilla : SizedBox(height: 28 + semanas * altoSemana, child: rejilla);
      },
    );
  }
}

class _Rejilla extends StatelessWidget {
  const _Rejilla({required this.dias, required this.hoy, required this.hueco, required this.semanas});

  final List<DiaLaboral> dias;
  final DateTime hoy;
  final int hueco;
  final int semanas;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        const _CabeceraSemana(),
        Expanded(
          child: Column(
            children: <Widget>[
              for (int s = 0; s < semanas; s++)
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      for (int c = 0; c < 7; c++)
                        Expanded(
                          child: _Celda(dia: _dia(s * 7 + c - hueco), hoy: hoy),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  DiaLaboral? _dia(int indice) => indice < 0 || indice >= dias.length ? null : dias[indice];
}

/// Celda de la rejilla: vacía fuera del mes; con menú y arrastre dentro
class _Celda extends StatelessWidget {
  const _Celda({required this.dia, required this.hoy});

  final DiaLaboral? dia;
  final DateTime hoy;

  @override
  Widget build(BuildContext context) {
    final DiaLaboral? d = dia;
    return d == null ? const SizedBox.shrink() : CalendarioDiaInteractiva(dia: d, hoy: hoy);
  }
}

/// Nombres de los días: completos o iniciales si las columnas son estrechas
class _CabeceraSemana extends StatelessWidget {
  const _CabeceraSemana();

  static const List<String> _nombres = <String>[
    'Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo', //
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) {
        final List<String> nombres = c.maxWidth / 7 < 90 ? CalendarioEstilo.diasSemana : _nombres;
        return Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(
            children: <Widget>[
              for (int i = 0; i < 7; i++)
                Expanded(
                  child: Text(
                    nombres[i],
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: i == 6 ? CalendarioEstilo.colorFestivo : AppColors.gray500,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
