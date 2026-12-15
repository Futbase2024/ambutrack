import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_typography.dart';
import 'package:ambutrack_web/features/auth/presentation/widgets/login/login_ambulance_illustration.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Panel izquierdo del login: marca, mensaje e ilustración sobre azul primario
class LoginBrandPanel extends StatelessWidget {
  const LoginBrandPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.primary,
      child: Padding(
        padding: const EdgeInsets.all(48),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const _BrandHeader(),
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 512),
                    child: const _BrandMessage(),
                  ),
                ),
              ),
            ),
            const _BrandFooter(),
          ],
        ),
      ),
    );
  }
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Container(
          width: 44,
          height: 44,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Image(image: AssetImage('lib/core/assets/logo_emertrack_simbolo.png')),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('EmerTrack', style: AppTypography.pageTitle.copyWith(color: Colors.white)),
            Text(
              'Plataforma de Transporte Sanitario',
              style: AppTypography.label.copyWith(color: Colors.white.withValues(alpha: 0.8)),
            ),
          ],
        ),
      ],
    );
  }
}

class _BrandMessage extends StatelessWidget {
  const _BrandMessage();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Gestión integral de transporte sanitario',
          style: GoogleFonts.inter(
            fontSize: 32,
            height: 1.25,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'Coordinación de servicios programados y urgentes, control de flota en tiempo real, '
          'cuadrantes y mantenimiento preventivo para centros de control en España.',
          style: AppTypography.body.copyWith(color: Colors.white.withValues(alpha: 0.85), height: 1.6),
        ),
        const SizedBox(height: 32),
        const LoginAmbulanceIllustration(),
      ],
    );
  }
}

class _BrandFooter extends StatelessWidget {
  const _BrandFooter();

  @override
  Widget build(BuildContext context) {
    return Text(
      'Centro de control · Transporte sanitario',
      style: AppTypography.label.copyWith(color: Colors.white.withValues(alpha: 0.75)),
    );
  }
}
