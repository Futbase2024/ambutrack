import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:ambutrack_web/features/auth/presentation/bloc/auth_state.dart';
import 'package:ambutrack_web/features/auth/presentation/widgets/login/login_brand_panel.dart';
import 'package:ambutrack_web/features/auth/presentation/widgets/login/login_form_card.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Ancho a partir del cual se muestra el panel de marca a la izquierda
const double _kAnchoDosColumnas = 1024;

/// Página de inicio de sesión: panel de marca + tarjeta de acceso
class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  void _onAuthState(BuildContext context, AuthState state) {
    if (state is AuthAuthenticated) {
      debugPrint('✅ LoginPage: Usuario autenticado, redirigiendo a /');
      context.go('/');
    } else if (state is AuthError) {
      debugPrint('❌ LoginPage: Error de autenticación - ${state.message}');
      showResultDialog(
        context: context,
        title: 'Error de autenticación',
        message: state.message,
        type: ResultType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfacePage,
      body: SafeArea(
        child: BlocConsumer<AuthBloc, AuthState>(
          listener: _onAuthState,
          builder: (BuildContext context, AuthState state) {
            final Widget acceso = _AccesoPanel(isLoading: state is AuthLoading);
            return LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                if (constraints.maxWidth < _kAnchoDosColumnas) {
                  return _AccesoPanel(isLoading: state is AuthLoading, mostrarLogo: true);
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    const Expanded(child: LoginBrandPanel()),
                    Expanded(child: acceso),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

/// Panel derecho: tarjeta de acceso centrada sobre el fondo de página
class _AccesoPanel extends StatelessWidget {
  const _AccesoPanel({required this.isLoading, this.mostrarLogo = false});

  final bool isLoading;

  /// En pantallas estrechas no hay panel de marca: se muestra el logo encima
  final bool mostrarLogo;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.surfacePage,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (mostrarLogo) ...<Widget>[
                const Image(image: AssetImage('lib/core/assets/logo_emertrack.png'), width: 120, height: 120),
                const SizedBox(height: 16),
              ],
              LoginFormCard(isLoading: isLoading),
            ],
          ),
        ),
      ),
    );
  }
}
