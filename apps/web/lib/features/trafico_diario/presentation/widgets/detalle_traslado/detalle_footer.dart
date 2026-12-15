import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/servicios/servicios/domain/entities/servicio_entity.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Footer profesional del diálogo de detalles con botones de acción
class DetalleFooter extends StatelessWidget {
  const DetalleFooter({
    required this.dialogContext,
    required this.traslado,
    required this.servicio,
    this.onEditarServicio,
    super.key,
  });

  final BuildContext dialogContext;
  final TrasladoEntity traslado;
  final ServicioEntity? servicio;
  final void Function(ServicioEntity servicio)? onEditarServicio;

  @override
  Widget build(BuildContext context) {
    final ServicioEntity? servicioActual = servicio;
    final void Function(ServicioEntity servicio)? onEditar = onEditarServicio;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: const BoxDecoration(
        color: AppColors.gray50,
        borderRadius: BorderRadius.only(bottomLeft: Radius.circular(12), bottomRight: Radius.circular(12)),
        border: Border(top: BorderSide(color: AppColors.gray200)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          // Info del traslado
          Row(
            children: <Widget>[
              const Icon(Icons.info_outline, size: 12, color: AppColors.textSecondaryLight),
              const SizedBox(width: 4),
              Text(
                'ID: ${traslado.id.substring(0, 8)}...',
                style: GoogleFonts.robotoMono(fontSize: 9, color: AppColors.textSecondaryLight),
              ),
            ],
          ),
          // Botones de acción
          Row(
            children: <Widget>[
              if (servicioActual != null && onEditar != null)
                TextButton.icon(
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                    onEditar(servicioActual);
                  },
                  icon: const Icon(Icons.edit_outlined, size: 14),
                  label: Text('Editar', style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600)),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.secondary,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  ),
                ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: () => Navigator.of(dialogContext).pop(),
                icon: const Icon(Icons.close, size: 14),
                label: Text('Cerrar', style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                  elevation: 0,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
