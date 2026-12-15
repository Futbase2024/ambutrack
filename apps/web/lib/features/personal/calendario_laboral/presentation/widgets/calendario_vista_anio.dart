import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/domain/calendario_laboral.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/widgets/calendario_estilo.dart';
import 'package:material_ui/material_ui.dart';

/// Año completo: 12 mini-meses (4, 3, 2 o 1 por fila según el ancho) con un color por día. Clic en un mes → vista mensual.
class CalendarioVistaAnio extends StatelessWidget {
  const CalendarioVistaAnio({
    required this.anio,
    required this.dias,
    required this.hoy,
    required this.onMes,
    super.key,
  });

  final int anio;
  final Map<DateTime, DiaLaboral> dias;
  final DateTime hoy;
  final ValueChanged<int> onMes;

  /// Alto mínimo de un mini-mes para que se lean los días
  static const double altoMinimoMes = 190;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) {
        final int columnas = c.maxWidth >= 900 ? 4 : (c.maxWidth >= 640 ? 3 : (c.maxWidth >= 420 ? 2 : 1));
        final int filas = (12 / columnas).ceil();
        // Con altura acotada se reparte el alto (mínimo legible); dentro de un scroll, alto fijo
        final double alto = c.hasBoundedHeight
            ? (c.maxHeight / filas).clamp(altoMinimoMes, double.infinity).toDouble()
            : altoMinimoMes;
        return GridView.builder(
          itemCount: 12,
          shrinkWrap: !c.hasBoundedHeight,
          physics: c.hasBoundedHeight ? null : const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columnas, mainAxisExtent: alto),
          itemBuilder: (BuildContext context, int i) => _MiniMes(
            mes: i + 1,
            dias: CalendarioLaboralCalculator.delMes(dias, anio, i + 1),
            hoy: hoy,
            onTap: () => onMes(i + 1),
          ),
        );
      },
    );
  }
}

class _MiniMes extends StatelessWidget {
  const _MiniMes({required this.mes, required this.dias, required this.hoy, required this.onTap});

  final int mes;
  final List<DiaLaboral> dias;
  final DateTime hoy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ResumenCalendario r = ResumenCalendario.de(dias);
    final int hueco = dias.first.fecha.weekday - 1;
    return Padding(
      padding: const EdgeInsets.all(4),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.gray200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _TituloMes(mes: mes, resumen: r),
                const SizedBox(height: 4),
                Row(
                  children: <Widget>[
                    for (final String d in CalendarioEstilo.diasSemana)
                      Expanded(
                        child: Text(
                          d,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 9, color: AppColors.gray400),
                        ),
                      ),
                  ],
                ),
                for (int s = 0; s < 6; s++)
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        for (int c = 0; c < 7; c++)
                          Expanded(
                            child: _MiniDia(dia: _dia(s * 7 + c - hueco), hoy: hoy),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  DiaLaboral? _dia(int i) => i < 0 || i >= dias.length ? null : dias[i];
}

class _TituloMes extends StatelessWidget {
  const _TituloMes({required this.mes, required this.resumen});

  final int mes;
  final ResumenCalendario resumen;

  @override
  Widget build(BuildContext context) {
    final List<String> partes = <String>[
      '${resumen.diasTurno} t.',
      if (resumen.guardias > 0) '${resumen.guardias} g.',
      if (resumen.diasVacaciones > 0) '${resumen.diasVacaciones} vac.',
      if (resumen.diasAusencia > 0) '${resumen.diasAusencia} aus.',
    ];
    return Row(
      children: <Widget>[
        Text(
          CalendarioEstilo.meses[mes - 1],
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.gray800),
        ),
        const Spacer(),
        Text(partes.join(' · '), style: const TextStyle(fontSize: 10, color: AppColors.gray500)),
      ],
    );
  }
}

class _MiniDia extends StatelessWidget {
  const _MiniDia({required this.dia, required this.hoy});

  final DiaLaboral? dia;
  final DateTime hoy;

  /// Hoy en azul; festivo trabajado o de ausencia en rojo
  BoxBorder? _borde(DiaLaboral d) {
    if (d.fecha == hoy) {
      return Border.all(color: AppColors.primary, width: 1.5);
    }
    return d.esFestivo ? Border.all(color: CalendarioEstilo.colorFestivo, width: 1.5) : null;
  }

  @override
  Widget build(BuildContext context) {
    final DiaLaboral? d = dia;
    if (d == null) {
      return const SizedBox.shrink();
    }
    final bool libre = d.tipo == TipoDiaLaboral.libre;
    final Color color = CalendarioEstilo.color(d);
    final bool rojo = d.esFestivo || d.fecha.weekday == DateTime.sunday;
    return Tooltip(
      message: <String>[
        '${d.fecha.day}/${d.fecha.month}',
        CalendarioEstilo.etiqueta(d),
        if (d.esFestivo) d.festivo!,
      ].join(' · '),
      waitDuration: const Duration(milliseconds: 300),
      child: Container(
        margin: const EdgeInsets.all(1),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: libre ? Colors.transparent : color.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(3),
          border: _borde(d),
        ),
        child: Text(
          '${d.fecha.day}',
          style: TextStyle(
            fontSize: 10,
            fontWeight: d.esFestivo ? FontWeight.w700 : FontWeight.w500,
            color: libre ? (rojo ? CalendarioEstilo.colorFestivo : AppColors.gray600) : Colors.white,
          ),
        ),
      ),
    );
  }
}
