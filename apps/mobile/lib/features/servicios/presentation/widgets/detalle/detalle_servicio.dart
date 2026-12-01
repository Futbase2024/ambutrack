import 'package:flutter/material.dart';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import 'detalle_seccion.dart';

/// Sección SERVICIO: conductor, vehículo y tipo de ambulancia
class DetalleServicio extends StatelessWidget {
  const DetalleServicio({super.key, required this.traslado});

  final TrasladoEntity traslado;

  @override
  Widget build(BuildContext context) {
    final List<Widget> datos = <Widget>[
      if (traslado.conductorNombre != null)
        DetalleDato(icon: Icons.person_outline, label: 'Conductor', value: traslado.conductorNombre!),
      if (traslado.vehiculoMatricula != null)
        DetalleDato(icon: Icons.directions_car, label: 'Vehículo', value: traslado.vehiculoMatricula!),
      if (traslado.tipoAmbulancia != null)
        DetalleDato(icon: Icons.medical_services_outlined, label: 'Tipo de ambulancia', value: traslado.tipoAmbulancia!),
    ];
    if (datos.isEmpty) return const SizedBox.shrink();

    return DetalleSeccion(
      icon: Icons.local_shipping,
      titulo: 'SERVICIO',
      color: AppColors.info,
      child: Column(
        children: <Widget>[
          for (int i = 0; i < datos.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: AppSizes.spacingMedium),
            datos[i],
          ],
        ],
      ),
    );
  }
}
