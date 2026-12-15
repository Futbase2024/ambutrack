import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import 'vestuario_comunes.dart';

/// Hoja con las acciones sobre una prenda propia. Devuelve el tipo de solicitud elegido
///
/// Si la prenda ya tiene una solicitud abierta, las acciones se muestran deshabilitadas.
Future<TipoSolicitudVestuario?> showPrendaAccionesSheet(
  BuildContext context, {
  required VestuarioEntity prenda,
  required bool enCurso,
}) {
  return showModalBottomSheet<TipoSolicitudVestuario>(
    context: context,
    backgroundColor: AppColors.surfaceCard,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => _PrendaAcciones(prenda: prenda, enCurso: enCurso),
  );
}

class _PrendaAcciones extends StatelessWidget {
  const _PrendaAcciones({required this.prenda, required this.enCurso});

  final VestuarioEntity prenda;
  final bool enCurso;

  static const List<(TipoSolicitudVestuario, String)> _acciones = <(TipoSolicitudVestuario, String)>[
    (TipoSolicitudVestuario.reposicion, 'Pedir reposición'),
    (TipoSolicitudVestuario.cambioTalla, 'Cambiar talla'),
    (TipoSolicitudVestuario.devolucion, 'Devolver'),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 20, 8, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                '${capitalizar(prenda.prenda)} · Talla ${prenda.talla}',
                style: AppTextStyles.titleSmall.copyWith(color: AppColors.onSurface),
              ),
            ),
            if (enCurso)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                child: Text(
                  'Ya tiene una solicitud en curso. Espera a que almacén la gestione.',
                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.warning),
                ),
              ),
            const SizedBox(height: 8),
            for (final (TipoSolicitudVestuario tipo, String texto) in _acciones)
              ListTile(
                enabled: !enCurso,
                leading: Icon(iconoTipoSolicitud(tipo), color: enCurso ? AppColors.gray400 : AppColors.primary),
                title: Text(texto, style: AppTextStyles.body),
                minTileHeight: 52,
                onTap: () => Navigator.of(context).pop(tipo),
              ),
          ],
        ),
      ),
    );
  }
}
