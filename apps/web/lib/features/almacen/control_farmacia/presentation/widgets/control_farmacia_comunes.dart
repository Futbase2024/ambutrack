import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/domain/caducidad_farmacia.dart';
import 'package:flutter/material.dart';

/// Colores de cada situación de caducidad
extension EstadoCaducidadColor on EstadoCaducidad {
  Color get color => switch (this) {
    EstadoCaducidad.caducada => AppColors.error,
    EstadoCaducidad.esteMes => AppColors.warning,
    EstadoCaducidad.proxima => AppColors.info,
    EstadoCaducidad.vigente => AppColors.gray600,
  };

  String get etiqueta => switch (this) {
    EstadoCaducidad.caducada => 'Caducado',
    EstadoCaducidad.esteMes => 'Caduca este mes',
    EstadoCaducidad.proxima => 'Caduca en ≤ 3 meses',
    EstadoCaducidad.vigente => 'Vigente',
  };
}

/// Etiqueta ajustada al texto (fondo suave del color)
class FarmaciaEtiqueta extends StatelessWidget {
  const FarmaciaEtiqueta({required this.texto, required this.color, this.icono, this.tooltip, super.key});

  final String texto;
  final Color color;
  final IconData? icono;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final Widget chip = Align(
      alignment: Alignment.centerLeft,
      child: IntrinsicWidth(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
            border: Border.all(color: color.withValues(alpha: 0.3)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (icono != null) ...<Widget>[Icon(icono, size: 13, color: color), const SizedBox(width: 4)],
              Text(
                texto,
                style: TextStyle(fontSize: AppSizes.fontXs, fontWeight: FontWeight.w600, color: color),
              ),
            ],
          ),
        ),
      ),
    );
    return tooltip == null ? chip : Tooltip(message: tooltip, child: chip);
  }
}

/// Fechas de caducidad en chips de color (solo se colorean si hay unidades)
class CaducidadesChips extends StatelessWidget {
  const CaducidadesChips({required this.fechas, required this.conUnidades, this.hoy, super.key});

  final List<DateTime> fechas;
  final bool conUnidades;
  final DateTime? hoy;

  @override
  Widget build(BuildContext context) {
    if (fechas.isEmpty) {
      return const Text('—', style: TextStyle(color: AppColors.gray400));
    }
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: <Widget>[
        for (final DateTime f in fechas)
          FarmaciaEtiqueta(
            texto: CaducidadFarmacia.formato(f),
            color: conUnidades ? CaducidadFarmacia.estado(f, hoy: hoy).color : AppColors.gray500,
            tooltip: conUnidades ? CaducidadFarmacia.estado(f, hoy: hoy).etiqueta : null,
          ),
      ],
    );
  }
}

/// Cabecera de sección dentro de las listas (VIALES, SUEROS, NEVERA...)
class SeccionFarmaciaCabecera extends StatelessWidget {
  const SeccionFarmaciaCabecera({required this.seccion, required this.total, super.key});

  final String seccion;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.infoSoft,
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.padding, vertical: AppSizes.spacingSmall),
      child: Text(
        '$seccion · $total',
        style: const TextStyle(fontSize: AppSizes.fontSmall, fontWeight: FontWeight.w700, color: AppColors.info),
      ),
    );
  }
}
