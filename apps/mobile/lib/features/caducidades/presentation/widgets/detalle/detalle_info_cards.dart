import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import 'detalle_info_widgets.dart';

/// Card con información principal (cantidad actual y mínima)
class DetalleInformacionPrincipalCard extends StatelessWidget {
  const DetalleInformacionPrincipalCard({super.key, required this.item});

  final StockVehiculoEntity item;

  @override
  Widget build(BuildContext context) {
    return _DetalleCard(
      shadowColor: AppColors.primary,
      children: [
        const DetalleSeccionTitulo('Información General'),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: DetalleInfoFieldBoxed(
                label: 'Cantidad Actual',
                value: '${item.cantidadActual}',
                unit: 'uds',
                icon: Icons.inventory_2_outlined,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: AppSizes.spacingMedium),
            Expanded(
              child: DetalleInfoFieldBoxed(
                label: 'Cantidad Mínima',
                value: '${item.cantidadMinima ?? 0}',
                unit: 'uds',
                icon: Icons.warning_amber_outlined,
                color: AppColors.warning,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Card con información de ubicación y lote
class DetalleUbicacionLoteCard extends StatelessWidget {
  const DetalleUbicacionLoteCard({super.key, required this.item});

  final StockVehiculoEntity item;

  @override
  Widget build(BuildContext context) {
    return _DetalleCard(
      shadowColor: AppColors.info,
      children: [
        const DetalleSeccionTitulo('Detalles Adicionales'),
        const SizedBox(height: 20),
        DetalleInfoField(
          label: 'Ubicación',
          value: item.ubicacion ?? 'No especificada',
          icon: Icons.location_on_outlined,
        ),
        const SizedBox(height: AppSizes.spacingMedium),
        DetalleInfoField(
          label: 'Lote',
          value: item.lote ?? 'No especificado',
          icon: Icons.qr_code_outlined,
        ),
      ],
    );
  }
}

/// Card base de las secciones del detalle
class _DetalleCard extends StatelessWidget {
  const _DetalleCard({required this.shadowColor, required this.children});

  final Color shadowColor;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 3,
      shadowColor: shadowColor.withValues(alpha: 0.15),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      ),
    );
  }
}
