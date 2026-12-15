import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_typography.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/oxigeno_flota_cubit.dart';
import 'package:ambutrack_web/features/home/presentation/widgets/panel/panel_card.dart';
import 'package:ambutrack_web/features/vehiculos/ficha/presentation/widgets/ficha_oxigeno_seccion.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Tarjeta de un vehículo con sus botellas de oxígeno; la cabecera abre la ficha del vehículo
class OxigenoVehiculoCard extends StatelessWidget {
  const OxigenoVehiculoCard({required this.vehiculo, super.key});

  final VehiculoOxigeno vehiculo;

  @override
  Widget build(BuildContext context) {
    final int bajas = vehiculo.botellas.where((BotellaOxigenoEntity b) => !b.sinLectura && b.bajo).length;
    return PanelCard(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => context.goNamed(
              'flota_ficha_vehiculo',
              pathParameters: <String, String>{'vehiculoId': vehiculo.vehiculoId},
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: <Widget>[
                  const Icon(Icons.local_shipping_outlined, size: 20, color: AppColors.primary),
                  const SizedBox(width: 10),
                  Text(vehiculo.matricula, style: AppTypography.monoCode.copyWith(fontWeight: FontWeight.w700)),
                  if (vehiculo.numeroInterno != null) ...<Widget>[
                    const SizedBox(width: 8),
                    Text(
                      'Nº ${vehiculo.numeroInterno}',
                      style: AppTypography.tableCell.copyWith(color: AppColors.onSurfaceMuted),
                    ),
                  ],
                  const Spacer(),
                  if (bajas > 0)
                    PanelPill(
                      text: bajas == 1 ? '1 baja' : '$bajas bajas',
                      color: AppColors.error,
                      background: AppColors.errorSoft,
                      dot: true,
                    ),
                  const SizedBox(width: 8),
                  const Icon(Icons.chevron_right_rounded, color: AppColors.onSurfaceMuted),
                ],
              ),
            ),
          ),
          for (final BotellaOxigenoEntity b in vehiculo.botellas) BotellaOxigenoFila(botella: b),
        ],
      ),
    );
  }
}
