import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import 'mi_turno_tarjeta.dart';

/// Leyenda de colores por tipo de turno
class MiCuadranteLeyenda extends StatelessWidget {
  const MiCuadranteLeyenda({super.key});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 16,
      runSpacing: 6,
      children: <Widget>[
        for (final TipoTurno t in TipoTurno.values) _Entrada(color: MiTurnoTarjeta.colorDe(t), texto: t.nombre),
        const _Entrada(color: AppColors.turnoGuardia, texto: 'Guardia (sáb, dom y festivos)'),
        const _Entrada(color: MiTurnoTarjeta.colorAusencia, texto: 'Ausencia / vacaciones'),
      ],
    );
  }
}

class _Entrada extends StatelessWidget {
  const _Entrada({required this.color, required this.texto});

  final Color color;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
        ),
        const SizedBox(width: 6),
        Text(texto, style: AppTextStyles.caption),
      ],
    );
  }
}
