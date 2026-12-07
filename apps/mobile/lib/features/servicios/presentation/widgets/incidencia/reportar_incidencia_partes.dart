import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../detalle/detalle_acciones_externas.dart';

/// Cabecera del panel: título, paciente y botones para llamarle sin salir
class IncidenciaSheetCabecera extends StatelessWidget {
  const IncidenciaSheetCabecera({required this.pacienteNombre, required this.telefonos, super.key});

  final String pacienteNombre;
  final List<String> telefonos;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSizes.paddingMedium, 20, AppSizes.paddingMedium, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.warning_amber_rounded, color: AppColors.warning, size: 28),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text('¿Qué ha pasado?', style: AppTextStyles.title),
                    Text(pacienteNombre, style: AppTextStyles.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ],
          ),
          if (telefonos.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final String t in telefonos)
                  OutlinedButton.icon(
                    onPressed: () => DetalleAccionesExternas.llamar(context, t),
                    icon: const Icon(Icons.phone, size: 18),
                    label: Text('Llamar $t'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primary),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Opción de mensaje predefinido: tarjeta grande, un toque
class MotivoIncidenciaTile extends StatelessWidget {
  const MotivoIncidenciaTile({required this.motivo, required this.seleccionado, required this.onTap, super.key});

  final MotivoIncidenciaTrasladoEntity motivo;
  final bool seleccionado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color color = seleccionado ? AppColors.warning : AppColors.gray300;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.spacingSmall),
      child: Material(
        color: seleccionado ? AppColors.warning.withValues(alpha: 0.08) : Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              border: Border.all(color: color, width: seleccionado ? 2 : 1),
              borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
            ),
            child: Row(
              children: <Widget>[
                Icon(
                  seleccionado ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                  color: seleccionado ? AppColors.warning : AppColors.gray400,
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(motivo.mensaje, style: AppTextStyles.body)),
                if (motivo.requiereNota)
                  const Icon(Icons.edit_note, color: AppColors.gray400, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Botones inferiores del panel
class IncidenciaSheetBotones extends StatelessWidget {
  const IncidenciaSheetBotones({required this.onEnviar, super.key});

  final VoidCallback? onEnviar;

  @override
  Widget build(BuildContext context) {
    final RoundedRectangleBorder forma = RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSizes.paddingMedium, 8, AppSizes.paddingMedium, 12),
      child: Row(
        children: <Widget>[
          Expanded(
            child: OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.gray700,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: forma,
              ),
              child: const Text('Cancelar'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: ElevatedButton.icon(
              onPressed: onEnviar,
              icon: const Icon(Icons.send),
              label: const Text('Enviar a coordinación'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.warning,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColors.gray200,
                padding: const EdgeInsets.symmetric(vertical: 14),
                elevation: 0,
                shape: forma,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
