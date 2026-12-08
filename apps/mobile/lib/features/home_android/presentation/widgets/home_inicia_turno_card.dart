import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';

/// Sustituye a la tarjeta del siguiente servicio cuando no hay turno abierto
class HomeIniciaTurnoCard extends StatelessWidget {
  const HomeIniciaTurnoCard({super.key});

  @override
  Widget build(BuildContext context) {
    return AppTarjeta(
      destacada: true,
      onTap: () => context.push('/registro-horario'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'SIN TURNO INICIADO',
            style: AppTextStyles.subtitle.copyWith(color: AppColors.primary, letterSpacing: 0.4),
          ),
          const SizedBox(height: 8),
          Text(
            'Ficha la entrada para ver tus servicios, tu vehículo y tus trámites.',
            style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w400, color: AppColors.onSurfaceMuted),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => context.push('/registro-horario'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              textStyle: AppTextStyles.subtitle,
            ),
            icon: const Icon(Icons.fingerprint_rounded, size: 20),
            label: const Text('Iniciar turno'),
          ),
        ],
      ),
    );
  }
}
