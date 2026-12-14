import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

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
        for (final TipoTurno t in TipoTurno.values)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: MiTurnoTarjeta.colorDe(t), borderRadius: BorderRadius.circular(3)),
              ),
              const SizedBox(width: 6),
              Text(t.nombre, style: AppTextStyles.caption),
            ],
          ),
      ],
    );
  }
}
