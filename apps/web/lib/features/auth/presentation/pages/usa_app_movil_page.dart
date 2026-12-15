import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_typography.dart';
import 'package:ambutrack_web/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:ambutrack_web/features/auth/presentation/bloc/auth_event.dart';
import 'package:ambutrack_web/features/auth/presentation/bloc/auth_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Ruta `/usa-app-movil`: única pantalla web para usuarios con solo roles operativos
/// (conductor / sanitario). Su trabajo está en la app móvil EmerTrack.
class UsaAppMovilPage extends StatelessWidget {
  const UsaAppMovilPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (AuthState _, AuthState current) => current is AuthUnauthenticated,
      listener: (BuildContext context, AuthState _) => context.go('/login'),
      child: const Scaffold(
        backgroundColor: AppColors.surfacePage,
        body: SafeArea(child: Center(child: SingleChildScrollView(child: _UsaAppMovilCard()))),
      ),
    );
  }
}

class _UsaAppMovilCard extends StatelessWidget {
  const _UsaAppMovilCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 460),
      margin: const EdgeInsets.all(24),
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outline),
        boxShadow: <BoxShadow>[BoxShadow(color: AppColors.gray900.withValues(alpha: 0.05), blurRadius: 12)],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.phone_iphone_rounded, size: 64, color: AppColors.primary),
          ),
          const SizedBox(height: 20),
          Text('Usa la app móvil', textAlign: TextAlign.center, style: AppTypography.sectionTitle),
          const SizedBox(height: 12),
          Text(
            'Tu trabajo como conductor o sanitario está en la app móvil EmerTrack: '
            'servicios asignados, fichaje, vehículo y checklists.\n\n'
            'La web es solo para coordinación y gestión. Descarga EmerTrack en tu móvil '
            'e inicia sesión con tu usuario de siempre.',
            textAlign: TextAlign.center,
            style: AppTypography.body.copyWith(color: AppColors.onSurfaceMuted, height: 1.45),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => context.read<AuthBloc>().add(const AuthLogoutRequested()),
              icon: const Icon(Icons.logout, size: 18),
              label: const Text('Cerrar sesión'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
