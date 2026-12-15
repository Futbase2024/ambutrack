import 'package:material_ui/material_ui.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';
import 'detalle_seccion.dart';

/// Avisos destacados del traslado: observaciones médicas y observaciones
/// (del traslado, del servicio y del paciente), tras la ruta (diseño Stitch).
class DetalleObservaciones extends StatelessWidget {
  const DetalleObservaciones({super.key, required this.traslado, this.paciente});

  final TrasladoEntity traslado;
  final PacienteEntity? paciente;

  /// Textos no vacíos y sin repetir (el traslado suele copiar los del servicio)
  static List<String> _unicos(List<String?> textos) {
    final List<String> res = <String>[];
    for (final String? t in textos) {
      final String limpio = (t ?? '').trim();
      if (limpio.isNotEmpty && !res.contains(limpio)) res.add(limpio);
    }
    return res;
  }

  @override
  Widget build(BuildContext context) {
    final TrasladoDatosServicioEntity? s = traslado.datosServicio;
    final List<String> medicas = _unicos(<String?>[traslado.observacionesMedicas, s?.observacionesMedicas]);
    final List<String> generales = _unicos(<String?>[traslado.observaciones, s?.observaciones]);
    final List<String> delPaciente = _unicos(<String?>[paciente?.observaciones]);
    if (medicas.isEmpty && generales.isEmpty && delPaciente.isEmpty) return const SizedBox.shrink();

    return Column(
      children: <Widget>[
        if (medicas.isNotEmpty)
          _Aviso(
            titulo: 'Observaciones médicas',
            textos: medicas,
            icon: Icons.medical_information,
            color: AppColors.warning,
          ),
        if (generales.isNotEmpty)
          _Aviso(
            titulo: 'Observaciones',
            textos: generales,
            icon: Icons.sticky_note_2_outlined,
            color: AppColors.info,
          ),
        if (delPaciente.isNotEmpty)
          _Aviso(
            titulo: 'Sobre el paciente',
            textos: delPaciente,
            icon: Icons.person_pin_outlined,
            color: AppColors.primary,
          ),
      ],
    );
  }
}

/// Aviso con fondo suave del color (10 %) y borde (30 %), como en el diseño
class _Aviso extends StatelessWidget {
  const _Aviso({required this.titulo, required this.textos, required this.icon, required this.color});

  final String titulo;
  final List<String> textos;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DetalleTarjeta(
      color: Color.alphaBlend(color.withValues(alpha: 0.1), AppColors.surfaceCard),
      borde: color.withValues(alpha: 0.3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, size: 20, color: color),
              const SizedBox(width: AppSizes.spacingSmall),
              Expanded(child: Text(titulo, style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface))),
            ],
          ),
          for (final String t in textos) ...<Widget>[
            const SizedBox(height: AppSizes.spacingXSmall),
            Text(t, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w400, color: AppColors.onSurface)),
          ],
        ],
      ),
    );
  }
}
