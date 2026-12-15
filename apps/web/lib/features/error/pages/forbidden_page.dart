import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/estados/app_estados.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Página 403 - Acceso denegado
///
/// Se muestra cuando un usuario autenticado intenta acceder a un módulo
/// para el cual no tiene permisos según su rol.
class ForbiddenPage extends StatelessWidget {
  const ForbiddenPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfacePage,
      body: SafeArea(
        child: AppEstadoPagina(
          icono: Icons.lock_outline,
          color: AppColors.warning,
          titulo: 'Sin permisos (403)',
          mensaje: 'Tu rol actual no tiene acceso a este módulo.\n'
              'Si lo necesitas, pide acceso a un administrador.',
          accionLabel: 'Ir al Dashboard',
          onAccion: () => context.go('/'),
        ),
      ),
    );
  }
}
