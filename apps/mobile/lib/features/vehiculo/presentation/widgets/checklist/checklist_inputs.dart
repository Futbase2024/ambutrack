import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../common/vehiculo_card_styles.dart';

/// Input de kilometraje actual del checklist.
class KilometrajeInput extends StatelessWidget {
  const KilometrajeInput({super.key, required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSizes.paddingMedium),
      color: Colors.white,
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.next,
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
        ],
        decoration: InputDecoration(
          labelText: 'Kilometraje actual *',
          hintText: 'Ej: 125000',
          prefixIcon: const Icon(Icons.speed),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          contentPadding: const EdgeInsets.symmetric(horizontal: AppSizes.paddingMedium, vertical: 14),
        ),
      ),
    );
  }
}

/// Input de observaciones generales del checklist.
class ObservacionesInput extends StatelessWidget {
  const ObservacionesInput({super.key, required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: AppSizes.paddingMedium, bottom: 80),
      padding: const EdgeInsets.all(AppSizes.paddingMedium),
      decoration: VehiculoCardStyles.tarjeta(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Observaciones Generales', style: AppTextStyles.subtitle.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          TextField(
            controller: controller,
            maxLines: 4,
            textInputAction: TextInputAction.newline,
            decoration: InputDecoration(
              hintText: 'Notas adicionales sobre el checklist...',
              hintStyle: AppTextStyles.bodySmall.copyWith(color: AppColors.gray400),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              contentPadding: const EdgeInsets.all(12),
            ),
          ),
        ],
      ),
    );
  }
}
