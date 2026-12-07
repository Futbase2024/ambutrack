import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/incidencias/incidencia_servicio_formato.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Constancia de las ediciones del conductor: qué decía antes de cada cambio
class IncidenciaEdicionesConductor extends StatelessWidget {
  const IncidenciaEdicionesConductor({required this.actualizaciones, this.fontSize = 12, super.key});

  final List<ActualizacionIncidenciaTraslado> actualizaciones;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    if (actualizaciones.isEmpty) {
      return const SizedBox.shrink();
    }
    final TextStyle estilo = GoogleFonts.inter(fontSize: fontSize, color: AppColors.gray500, height: 1.3);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (final ActualizacionIncidenciaTraslado a in actualizaciones)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(Icons.edit_note, size: fontSize + 2, color: AppColors.warning),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Editada por el conductor ${IncidenciaServicioFormato.fechaHora(a.fecha)} · '
                    'antes: "${a.mensajeAnterior}"'
                    '${(a.notaAnterior?.isNotEmpty ?? false) ? ' (nota: ${a.notaAnterior})' : ''}',
                    style: estilo,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
