import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/widgets/calendario_estilo.dart';
import 'package:material_ui/material_ui.dart';

/// Elemento de la leyenda (compartido con el PDF)
class ElementoLeyenda {
  const ElementoLeyenda(this.color, this.texto);

  final Color color;
  final String texto;
}

/// Leyenda de colores del calendario laboral
class CalendarioLeyenda extends StatelessWidget {
  const CalendarioLeyenda({super.key});

  static const List<ElementoLeyenda> elementos = <ElementoLeyenda>[
    ElementoLeyenda(AppColors.success, 'Mañana'),
    ElementoLeyenda(AppColors.turnoNaranja, 'Tarde'),
    ElementoLeyenda(AppColors.turnoAzul, 'Noche / 12h noche'),
    ElementoLeyenda(AppColors.turnoTurquesa, '12h día'),
    ElementoLeyenda(AppColors.turnoMorado, '24 horas'),
    ElementoLeyenda(AppColors.turnoGris, 'Personalizado'),
    ElementoLeyenda(AppColors.turnoGuardia, 'Guardia (sáb, dom y festivos)'),
    ElementoLeyenda(AppColors.info, 'Vacaciones'),
    ElementoLeyenda(AppColors.error, 'Baja'),
    ElementoLeyenda(AppColors.warning, 'Otras ausencias'),
    ElementoLeyenda(CalendarioEstilo.colorLibre, 'Libre'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (final ElementoLeyenda e in elementos) _Fila(color: e.color, texto: e.texto),
        const _Fila(color: CalendarioEstilo.colorFestivo, texto: 'Festivo (número en rojo)', borde: true),
        for (final EstadoFichajeDia f in EstadoFichajeDia.values)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              children: <Widget>[
                Icon(f.icono, size: 14, color: f.color),
                const SizedBox(width: 8),
                Text(
                  f == EstadoFichajeDia.correcto ? 'Fichaje correcto' : 'Incidencia de fichaje',
                  style: const TextStyle(fontSize: 12, color: AppColors.gray700),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Fila extends StatelessWidget {
  const _Fila({required this.color, required this.texto, this.borde = false});

  final Color color;
  final String texto;
  final bool borde;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: <Widget>[
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: borde ? Colors.white : color,
              borderRadius: BorderRadius.circular(3),
              border: borde ? Border.all(color: color, width: 1.5) : null,
            ),
          ),
          const SizedBox(width: 8),
          Text(texto, style: const TextStyle(fontSize: 12, color: AppColors.gray700)),
        ],
      ),
    );
  }
}
