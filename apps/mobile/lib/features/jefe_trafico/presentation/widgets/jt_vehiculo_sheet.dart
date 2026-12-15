import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';
import '../../../servicios/presentation/widgets/traslado_formato.dart';
import '../../routes/jt_rutas.dart';
import '../cubit/jt_flota_cubit.dart';
import '../utils/jt_formato.dart';

/// Hoja con la última posición del vehículo y sus traslados de hoy
Future<void> mostrarVehiculoFlota(BuildContext context, JtVehiculoFlota item) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: AppColors.surfaceCard,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (BuildContext sheetContext) => _VehiculoSheet(
      item: item,
      onAbrir: (String id) {
        Navigator.of(sheetContext).pop();
        context.push<void>(JtRutas.traslado(id));
      },
    ),
  );
}

class _VehiculoSheet extends StatelessWidget {
  const _VehiculoSheet({required this.item, required this.onAbrir});

  final JtVehiculoFlota item;
  final ValueChanged<String> onAbrir;

  @override
  Widget build(BuildContext context) {
    final UbicacionVehiculoEntity? u = item.ubicacion;
    final double? vel = u?.velocidadKmh;
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.75),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          children: <Widget>[
            Text(etiquetaVehiculo(item.vehiculo), style: AppTextStyles.title.copyWith(color: AppColors.onSurface)),
            const SizedBox(height: 12),
            JefaturaDato(
              etiqueta: 'Última posición',
              valor: u == null ? 'Sin datos en 7 días' : antiguedad(u.timestamp),
            ),
            if (vel != null) JefaturaDato(etiqueta: 'Velocidad', valor: '${vel.round()} km/h'),
            JefaturaDato(etiqueta: 'Traslados hoy', valor: '${item.traslados.length}'),
            const SizedBox(height: 8),
            if (item.traslados.isEmpty) const JefaturaVacio('Sin traslados asignados hoy.'),
            for (final TrasladoEntity t in item.traslados)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                onTap: () => onAbrir(t.id),
                leading: Text(
                  TrasladoFormato.hora(t),
                  style: AppTextStyles.subtitle.copyWith(color: AppColors.primary),
                ),
                title: Text(pacienteTraslado(t), maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: AppBadgeEstado(estilo: estiloEstadoTraslado(t)),
              ),
          ],
        ),
      ),
    );
  }
}
