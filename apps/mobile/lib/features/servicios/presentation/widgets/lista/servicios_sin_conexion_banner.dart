import 'package:material_ui/material_ui.dart';

import '../../../../../core/realtime/connection_manager.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';

/// Franja gris "Sin conexión · mostrando datos guardados" (diseño Stitch)
///
/// Se muestra mientras el tiempo real está reconectando o ha fallado: la lista
/// sigue enseñando lo último recibido. Si la reconexión falló, tocar la franja
/// fuerza un nuevo intento.
class ServiciosSinConexionBanner extends StatelessWidget {
  const ServiciosSinConexionBanner({super.key, required this.connectionManager});

  final RealtimeConnectionManager connectionManager;

  static bool _sinConexion(RealtimeConnectionState? s) =>
      s != null && (s.status == ConnectionStatus.reconnecting || s.status == ConnectionStatus.failed);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<RealtimeConnectionState>(
      stream: connectionManager.connectionState,
      initialData: connectionManager.currentState,
      builder: (BuildContext context, AsyncSnapshot<RealtimeConnectionState> snapshot) {
        final RealtimeConnectionState? estado = snapshot.data;
        if (!_sinConexion(estado)) return const SizedBox.shrink();
        final bool fallida = estado!.hasFailed;
        return _Franja(
          texto: fallida
              ? 'Sin conexión · mostrando datos guardados · Toca para reintentar'
              : 'Sin conexión · mostrando datos guardados',
          onTap: fallida ? connectionManager.forceReconnect : null,
        );
      },
    );
  }
}

class _Franja extends StatelessWidget {
  const _Franja({required this.texto, this.onTap});

  final String texto;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      button: onTap != null,
      child: Material(
        color: AppColors.surfaceSubtle,
        child: InkWell(
          onTap: onTap,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.outline))),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                const Icon(Icons.cloud_off_outlined, size: 18, color: AppColors.onSurfaceMuted),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    texto,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.caption.copyWith(color: AppColors.onSurface, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
