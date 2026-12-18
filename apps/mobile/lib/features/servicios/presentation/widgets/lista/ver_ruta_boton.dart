import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/theme/app_colors.dart';

/// Abre la ruta compartida completa del [dia] (mapa + paradas en orden)
class VerRutaBoton extends StatelessWidget {
  const VerRutaBoton({super.key, required this.dia});

  final DateTime dia;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () => context.push('/servicios/ruta', extra: dia),
        icon: const Icon(Icons.map_outlined),
        label: const Text('Ver ruta completa en el mapa'),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.primary),
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }
}
