import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../features/alertas_turno/presentation/widgets/alertas_turno_badge.dart';
import '../../../features/notificaciones/presentation/bloc/notificaciones_bloc.dart';
import '../../../features/notificaciones/presentation/bloc/notificaciones_state.dart';
import '../../../features/notificaciones/presentation/widgets/notificacion_badge.dart';
import '../../theme/app_icons.dart';
import '../dialogs/logout_flow.dart';
import 'main_layout_drawer.dart';

/// Layout principal de AmbuTrack Mobile
///
/// Proporciona AppBar con Drawer de navegación y logout
class MainLayout extends StatelessWidget {
  const MainLayout({
    required this.child,
    required this.isHomePage,
    required this.currentLocation,
    super.key,
  });

  final Widget child;
  final bool isHomePage;
  final String currentLocation;

  String _getPageTitle() {
    debugPrint('📍 [MainLayout] Obteniendo título para: $currentLocation');
    switch (currentLocation) {
      case '/':
        return 'EmerTrack';
      case '/registro-horario':
        return 'Registro Horario';
      // Checklist Ambulancia se accede desde Mi Vehículo
      case '/partes-diarios':
        return 'Parte diario';
      case '/incidencias':
        return 'Incidencias';
      case '/perfil':
        return 'Mi Perfil';
      case '/notificaciones':
        return 'Notificaciones';
      default:
        return 'EmerTrack';
    }
  }

  @override
  Widget build(BuildContext context) {
    debugPrint('📍 [MainLayout] Build - Ubicación: $currentLocation, isHomePage: $isHomePage');

    return Scaffold(
      appBar: AppBar(
        title: Text(_getPageTitle()),
        actions: <Widget>[
          // Caducidades pendientes (oculto si todo está en orden)
          const AlertasTurnoBadge(),
          // Badge de notificaciones
          // Nota: Usamos BlocProvider.value para compartir la instancia creada en app.dart
          // que ya está inicializada después de la autenticación.
          BlocProvider.value(
            value: context.read<NotificacionesBloc>(),
            child: BlocBuilder<NotificacionesBloc, NotificacionesState>(
              builder: (context, state) {
                final conteoNoLeidas = state.maybeWhen(
                  loaded: (_, conteo, __) => conteo,
                  orElse: () => 0,
                );
                return NotificacionBadge(
                  conteoNoLeidas: conteoNoLeidas,
                  onTap: () => context.push('/notificaciones'),
                );
              },
            ),
          ),
          // Botón de logout rápido
          IconButton(
            icon: const Icon(AppIcons.logout),
            tooltip: 'Cerrar Sesión',
            onPressed: () => iniciarLogout(context),
          ),
        ],
      ),
      drawer: isHomePage ? MainLayoutDrawer(currentLocation: currentLocation) : null,
      body: SafeArea(child: child),
    );
  }
}
