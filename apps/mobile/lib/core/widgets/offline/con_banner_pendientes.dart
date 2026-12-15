import 'package:material_ui/material_ui.dart';

import '../../di/injection.dart';
import '../../services/sincronizacion_offline_service.dart';
import 'pendientes_sync_banner.dart';

/// Pone encima de [child] el banner de "cambios guardados sin conexión"
/// (fichajes, checklists, incidencias…). "Enviar" fuerza la sincronización.
class ConBannerPendientes extends StatelessWidget {
  const ConBannerPendientes({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        PendientesSyncBanner(
          onReintentar: () async {
            await getIt<SincronizacionOfflineService>().sincronizarAhora();
          },
        ),
        Expanded(child: child),
      ],
    );
  }
}
