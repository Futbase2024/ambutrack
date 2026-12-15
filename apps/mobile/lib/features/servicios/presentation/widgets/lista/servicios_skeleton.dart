import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/widgets/loading/app_skeleton.dart';

/// Carga de "Mis servicios" (diseño Stitch "Cargando"): cabecera de franja
/// y tres tarjetas con la forma de un servicio
class ServiciosSkeleton extends StatelessWidget {
  const ServiciosSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Cargando servicios',
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
        children: const <Widget>[
          Row(
            children: <Widget>[
              AppSkeleton(width: 104, height: 22, radius: 6),
              Spacer(),
              AppSkeleton(width: 84, height: 14, radius: 6),
            ],
          ),
          SizedBox(height: 16),
          _TarjetaSkeleton(),
          SizedBox(height: 12),
          _TarjetaSkeleton(),
          SizedBox(height: 12),
          _TarjetaSkeleton(),
        ],
      ),
    );
  }
}

/// Hora + badge, paciente, origen, destino y movilidad
class _TarjetaSkeleton extends StatelessWidget {
  const _TarjetaSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outline),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              AppSkeleton(width: 64, height: 24, radius: 6),
              Spacer(),
              AppSkeleton(width: 88, height: 24, radius: 999),
            ],
          ),
          SizedBox(height: 14),
          _Linea(fraccion: 0.45, alto: 18),
          SizedBox(height: 12),
          _Linea(fraccion: 0.7, alto: 14),
          SizedBox(height: 10),
          _Linea(fraccion: 0.6, alto: 14),
          SizedBox(height: 14),
          _Linea(fraccion: 0.35, alto: 12),
        ],
      ),
    );
  }
}

/// Línea de ancho proporcional a la tarjeta (no desborda en pantallas estrechas)
class _Linea extends StatelessWidget {
  const _Linea({required this.fraccion, required this.alto});

  final double fraccion;
  final double alto;

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      widthFactor: fraccion,
      child: AppSkeleton(height: alto, radius: 6),
    );
  }
}
