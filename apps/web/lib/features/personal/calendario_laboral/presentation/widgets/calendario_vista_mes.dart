import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/domain/calendario_laboral.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/widgets/calendario_dia_celda.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/widgets/calendario_estilo.dart';
import 'package:flutter/material.dart';

/// Rejilla mensual lunes-domingo con una celda por día
class CalendarioVistaMes extends StatelessWidget {
  const CalendarioVistaMes({required this.dias, required this.hoy, super.key});

  /// Días del mes en orden (1..n)
  final List<DiaLaboral> dias;
  final DateTime hoy;

  @override
  Widget build(BuildContext context) {
    final int huecoInicial = dias.first.fecha.weekday - 1;
    final int semanas = ((huecoInicial + dias.length) / 7).ceil();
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
                          child: _Celda(dia: _dia(s * 7 + c - huecoInicial), hoy: hoy),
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

/// Celda de la rejilla: vacía fuera del mes
class _Celda extends StatelessWidget {
  const _Celda({required this.dia, required this.hoy});

  final DiaLaboral? dia;
  final DateTime hoy;

  @override
  Widget build(BuildContext context) {
    final DiaLaboral? d = dia;
    return d == null ? const SizedBox.shrink() : CalendarioDiaCelda(dia: d, hoy: hoy);
  }
}

class _CabeceraSemana extends StatelessWidget {
  const _CabeceraSemana();

  static const List<String> _nombres = <String>[
    'Lunes',
    'Martes',
    'Miércoles',
    'Jueves',
    'Viernes',
    'Sábado',
    'Domingo',
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: <Widget>[
          for (int i = 0; i < 7; i++)
            Expanded(
              child: Text(
                _nombres[i],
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
  }
}
