import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/estados/app_estados.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Página 404 - Ruta inexistente
class NotFoundPage extends StatelessWidget {
  const NotFoundPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfacePage,
      body: SafeArea(
        child: AppEstadoPagina(
          codigo: '404',
          titulo: 'Página no encontrada',
          mensaje: 'El recurso solicitado no existe o ha sido movido.',
          accionLabel: 'Ir al Dashboard',
          onAccion: () => context.go('/'),
        ),
      ),
    );
  }
}
