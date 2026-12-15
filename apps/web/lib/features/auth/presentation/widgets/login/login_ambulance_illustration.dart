import 'package:material_ui/material_ui.dart';

/// Ilustración de ambulancia frente al hospital del panel de marca del login
/// (misma escena que el estado "sin servicios" de la app móvil)
class LoginAmbulanceIllustration extends StatelessWidget {
  const LoginAmbulanceIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 480),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.25), width: 4),
          boxShadow: <BoxShadow>[
            BoxShadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: 24, offset: const Offset(0, 8)),
          ],
        ),
        child: const AspectRatio(
          aspectRatio: 640 / 478,
          child: Image(image: AssetImage('lib/core/assets/ambulancia_login.png'), fit: BoxFit.cover),
        ),
      ),
    );
  }
}
