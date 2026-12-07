import 'package:flutter/material.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';

/// Avisos destacados del traslado: observaciones médicas y observaciones
/// (del traslado, del servicio y del paciente). Va arriba del todo porque es
/// lo primero que tiene que leer el técnico.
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

    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSizes.paddingMedium, 12, AppSizes.paddingMedium, 0),
      child: Column(
        children: <Widget>[
          if (medicas.isNotEmpty)
            _Aviso(
              titulo: 'OBSERVACIONES MÉDICAS',
              textos: medicas,
              icon: Icons.medical_information,
              color: AppColors.error,
            ),
          if (generales.isNotEmpty)
            _Aviso(titulo: 'OBSERVACIONES', textos: generales, icon: Icons.sticky_note_2_outlined, color: AppColors.warning),
          if (delPaciente.isNotEmpty)
            _Aviso(titulo: 'SOBRE EL PACIENTE', textos: delPaciente, icon: Icons.person_pin_outlined, color: AppColors.info),
        ],
      ),
    );
  }
}

class _Aviso extends StatelessWidget {
  const _Aviso({required this.titulo, required this.textos, required this.icon, required this.color});

  final String titulo;
  final List<String> textos;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: AppSizes.spacingSmall),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        border: Border.all(color: color.withValues(alpha: 0.45), width: 1.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 22, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(titulo, style: AppTextStyles.overline.copyWith(color: color)),
                for (final String t in textos) ...<Widget>[
                  const SizedBox(height: AppSizes.spacingXSmall),
                  Text(t, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600, color: AppColors.gray900)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
