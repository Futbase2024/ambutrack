import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'connection_manager.dart';

/// Widget que muestra el estado de la conexión Realtime
///
/// Diseño:
/// - Conectado: Badge verde discreto con icono ✓
/// - Conectando/Reconectando: Badge amarillo con spinner
/// - Desconectado: No se muestra
/// - Error: Badge rojo con icono ! y opción de reconexión manual
///
/// Uso:
/// ```dart
/// ConnectionStatusIndicator(
///   connectionManager: manager,
/// )
/// ```
class ConnectionStatusIndicator extends StatelessWidget {
  final RealtimeConnectionManager connectionManager;
  final bool showWhenConnected;

  const ConnectionStatusIndicator({
    super.key,
    required this.connectionManager,
    this.showWhenConnected = false,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<RealtimeConnectionState>(
      stream: connectionManager.connectionState,
      initialData: connectionManager.currentState,
      builder: (context, snapshot) {
        final state = snapshot.data;
        if (state == null) return const SizedBox.shrink();

        // No mostrar nada si está desconectado o conectado (opcional)
        if (state.status == ConnectionStatus.disconnected) {
          return const SizedBox.shrink();
        }

        if (state.status == ConnectionStatus.connected && !showWhenConnected) {
          return const SizedBox.shrink();
        }

        return _IndicadorEstado(
          state: state,
          onRetry: connectionManager.forceReconnect,
        );
      },
    );
  }
}

/// Badge con icono, texto y (si falla) botón de reintento
class _IndicadorEstado extends StatelessWidget {
  const _IndicadorEstado({required this.state, required this.onRetry});

  final RealtimeConnectionState state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final config = _StatusConfig.of(state.status);

    return Semantics(
      liveRegion: true,
      label: 'Estado de la conexión: ${config.label}',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: config.color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: config.color.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            _IconoEstado(config: config, isConnecting: state.isConnecting, size: 14, spinnerSize: 12),
            const SizedBox(width: 8),
            ExcludeSemantics(
              child: Text(config.label, style: AppTextStyles.caption.copyWith(color: config.color)),
            ),
            if (state.status == ConnectionStatus.failed) ...<Widget>[
              const SizedBox(width: 8),
              _BotonReintentar(onTap: onRetry),
            ],
          ],
        ),
      ),
    );
  }
}

/// Icono de estado o spinner mientras se conecta
class _IconoEstado extends StatelessWidget {
  const _IconoEstado({
    required this.config,
    required this.isConnecting,
    required this.size,
    required this.spinnerSize,
  });

  final _StatusConfig config;
  final bool isConnecting;
  final double size;
  final double spinnerSize;

  @override
  Widget build(BuildContext context) {
    if (isConnecting) {
      return SizedBox(
        width: spinnerSize,
        height: spinnerSize,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          valueColor: AlwaysStoppedAnimation<Color>(config.color),
        ),
      );
    }
    return Icon(config.icon, size: size, color: config.color);
  }
}

/// Botón compacto "Reintentar" para forzar la reconexión
class _BotonReintentar extends StatelessWidget {
  const _BotonReintentar({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Reintentar conexión',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: AppColors.error.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: ExcludeSemantics(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Icon(Icons.refresh, size: 12, color: AppColors.error),
                const SizedBox(width: 4),
                Text(
                  'Reintentar',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.error,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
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

/// Configuración de estilo para cada estado
class _StatusConfig {
  final String label;
  final Color color;
  final IconData icon;

  const _StatusConfig({
    required this.label,
    required this.color,
    required this.icon,
  });

  static _StatusConfig of(ConnectionStatus status) {
    switch (status) {
      case ConnectionStatus.connected:
        return const _StatusConfig(label: 'Conectado', color: AppColors.success, icon: Icons.check_circle);
      case ConnectionStatus.connecting:
        return const _StatusConfig(label: 'Conectando...', color: AppColors.warning, icon: Icons.wifi_find);
      case ConnectionStatus.reconnecting:
        return const _StatusConfig(label: 'Reconectando...', color: AppColors.warning, icon: Icons.sync);
      case ConnectionStatus.failed:
        return const _StatusConfig(label: 'Sin conexión', color: AppColors.error, icon: Icons.error);
      case ConnectionStatus.disconnected:
        return const _StatusConfig(label: 'Desconectado', color: AppColors.gray500, icon: Icons.cloud_off);
    }
  }
}

/// Versión compacta del indicador (solo icono)
class ConnectionStatusIcon extends StatelessWidget {
  final RealtimeConnectionManager connectionManager;

  const ConnectionStatusIcon({
    super.key,
    required this.connectionManager,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<RealtimeConnectionState>(
      stream: connectionManager.connectionState,
      initialData: connectionManager.currentState,
      builder: (context, snapshot) {
        final state = snapshot.data;
        if (state == null ||
            state.status == ConnectionStatus.disconnected ||
            state.status == ConnectionStatus.connected) {
          return const SizedBox.shrink();
        }

        final config = _StatusConfig.of(state.status);

        return Semantics(
          liveRegion: true,
          label: 'Estado de la conexión: ${config.label}',
          child: Tooltip(
            message: config.label,
            excludeFromSemantics: true,
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: config.color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: _IconoEstado(config: config, isConnecting: state.isConnecting, size: 16, spinnerSize: 16),
            ),
          ),
        );
      },
    );
  }
}
