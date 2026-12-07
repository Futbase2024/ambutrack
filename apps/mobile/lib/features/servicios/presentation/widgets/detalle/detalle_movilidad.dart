import 'package:flutter/material.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../traslado_movilidad.dart';
import 'detalle_seccion.dart';

/// Sección CÓMO VIAJA: modo de traslado (sentado, silla, camilla...),
/// acompañantes y si necesita ayuda. Se muestra siempre, también "Sentado",
/// para que la dotación no tenga que deducirlo por ausencia de iconos.
class DetalleMovilidad extends StatelessWidget {
  const DetalleMovilidad({super.key, required this.traslado});

  final TrasladoEntity traslado;

  @override
  Widget build(BuildContext context) {
    final ModoTraslado modo = ModoTraslado.de(traslado);
    final bool ayuda = traslado.requiereAyuda ?? false;
    return DetalleSeccion(
      icon: Icons.airline_seat_recline_normal,
      titulo: 'CÓMO VIAJA EL PACIENTE',
      color: AppColors.primary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _ModoDestacado(modo: modo),
          const SizedBox(height: AppSizes.spacingMedium),
          DetalleDato(
            icon: Icons.person_add_alt_1_outlined,
            label: 'Acompañantes',
            value: TrasladoMovilidad.textoAcompanantes(traslado),
          ),
          const SizedBox(height: AppSizes.spacingMedium),
          DetalleDato(
            icon: ayuda ? Icons.people : Icons.people_outline,
            label: 'Ayuda para subir/bajar',
            value: TrasladoMovilidad.textoAyuda(traslado),
          ),
        ],
      ),
    );
  }
}

/// Bloque grande con el modo de traslado (lo primero que debe ver la dotación)
class _ModoDestacado extends StatelessWidget {
  const _ModoDestacado({required this.modo});

  final ModoTraslado modo;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSizes.paddingMedium),
      decoration: BoxDecoration(
        color: modo.color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        border: Border.all(color: modo.color.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: <Widget>[
          Icon(modo.icon, size: 32, color: modo.color),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text('Modo de traslado', style: AppTextStyles.caption),
                const SizedBox(height: 2),
                Text(
                  modo.texto.toUpperCase(),
                  style: AppTextStyles.body.copyWith(
                    color: modo.color,
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
