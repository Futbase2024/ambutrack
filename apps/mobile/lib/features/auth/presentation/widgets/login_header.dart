import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';

/// Cabecera del login: logo EmerTrack en tarjeta, título y subtítulo.
class LoginHeader extends StatelessWidget {
  const LoginHeader({required this.esCompartido, super.key});

  /// Dispositivo compartido de ambulancia (cambia el subtítulo)
  final bool esCompartido;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Container(
          width: 96,
          height: 96,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.outline),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: AppColors.onSurface.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Image.asset('lib/assets/images/logo_emertrack.png', fit: BoxFit.contain),
        ),
        const SizedBox(height: 16),
        const Text(
          'Bienvenido',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            height: 30 / 24,
            letterSpacing: -0.3,
            color: AppColors.onSurface,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          esCompartido ? 'Dispositivo de ambulancia' : 'Accede con tu DNI para iniciar turno',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 15, height: 22 / 15, color: AppColors.onSurfaceMuted),
        ),
      ],
    );
  }
}
