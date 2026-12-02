import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../caducidades_dialogos.dart';
import 'detalle_info_widgets.dart';

/// Sección de acciones principales (Editar, Eliminar)
class DetalleAccionesPrincipales extends StatelessWidget {
  const DetalleAccionesPrincipales({
    super.key,
    required this.item,
    required this.vehiculoId,
  });

  final StockVehiculoEntity item;
  final String vehiculoId;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const DetalleSeccionTitulo('Acciones'),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _BotonAccion(
                label: 'Editar',
                icon: Icons.edit,
                color: AppColors.secondary,
                relleno: true,
                onPressed: () => mostrarDialogoEditarCaducidad(context, item: item),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _BotonAccion(
                label: 'Eliminar',
                icon: Icons.delete_outline,
                color: AppColors.error,
                relleno: false,
                onPressed: () => confirmarEliminarCaducidad(context, item: item, vehiculoId: vehiculoId),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Sección de acciones secundarias (Solicitar Reposición, Registrar Incidencia)
class DetalleAccionesSecundarias extends StatelessWidget {
  const DetalleAccionesSecundarias({
    super.key,
    required this.item,
    required this.vehiculoId,
  });

  final StockVehiculoEntity item;
  final String vehiculoId;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const DetalleSeccionTitulo('Acciones Adicionales'),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: _BotonAccion(
            label: 'Solicitar Reposición',
            icon: Icons.refresh,
            color: AppColors.primary,
            relleno: true,
            onPressed: () => mostrarDialogoSolicitudReposicion(context, item: item, vehiculoId: vehiculoId),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: _BotonAccion(
            label: 'Registrar Incidencia',
            icon: Icons.report_problem_outlined,
            color: AppColors.error,
            relleno: false,
            onPressed: () => mostrarDialogoRegistrarIncidencia(context, item: item, vehiculoId: vehiculoId),
          ),
        ),
      ],
    );
  }
}

/// Botón de acción del detalle (relleno u contorneado), alto mínimo 48px
class _BotonAccion extends StatelessWidget {
  const _BotonAccion({
    required this.label,
    required this.icon,
    required this.color,
    required this.relleno,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final Color color;
  final bool relleno;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    const EdgeInsets padding = EdgeInsets.symmetric(vertical: AppSizes.paddingMedium);
    const Size minimo = Size(0, AppSizes.buttonHeightLarge);
    final RoundedRectangleBorder forma = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
    );
    final Widget texto = Text(label, style: AppTextStyles.button.copyWith(fontWeight: FontWeight.w600));

    if (relleno) {
      return ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 20),
        label: texto,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          padding: padding,
          minimumSize: minimo,
          elevation: 2,
          shape: forma,
        ),
      );
    }
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
      label: texto,
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        padding: padding,
        minimumSize: minimo,
        side: BorderSide(color: color, width: 2),
        shape: forma,
      ),
    );
  }
}
