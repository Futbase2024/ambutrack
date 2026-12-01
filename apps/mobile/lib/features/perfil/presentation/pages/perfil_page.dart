import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_sizes.dart';
import '../../../../core/widgets/dialogs/logout_flow.dart';
import '../../../../core/widgets/states/states.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../widgets/ajustes_dispositivo_card.dart';
import '../widgets/perfil_widgets.dart';

/// Página de Perfil de Usuario
///
/// Muestra información del usuario autenticado y opciones de configuración.
class PerfilPage extends StatelessWidget {
  const PerfilPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi Perfil'),
      ),
      body: SafeArea(
        child: BlocBuilder<AuthBloc, AuthState>(
          builder: (context, state) {
            // Mostrar loading si está cargando
            if (state is AuthLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            // Si no está autenticado, mostrar mensaje
            if (state is! AuthAuthenticated) {
              return const AppEmptyState(
                icon: Icons.person_off_outlined,
                title: 'No has iniciado sesión',
              );
            }

            final user = state.user;

            return ListView(
              padding: const EdgeInsets.all(AppSizes.paddingMedium),
              children: <Widget>[
                PerfilCabecera(user: user),
                const SizedBox(height: AppSizes.spacingXLarge),
                PerfilInfoCard(user: user),
                const SizedBox(height: AppSizes.spacingMedium),
                const _OpcionesCard(),
                const SizedBox(height: AppSizes.spacingMedium),
                // Seguridad y dispositivo
                const AjustesDispositivoCard(),
                const SizedBox(height: AppSizes.spacingMedium),
                // Cerrar sesión
                Card(
                  child: PerfilOpcion(
                    icon: Icons.logout,
                    title: 'Cerrar Sesión',
                    textColor: AppColors.error,
                    onTap: () => iniciarLogout(context),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Accesos rápidos a otras secciones
class _OpcionesCard extends StatelessWidget {
  const _OpcionesCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: <Widget>[
          PerfilOpcion(
            icon: Icons.schedule,
            title: 'Mis Horarios',
            onTap: () => context.push('/registro-horario'),
          ),
          const Divider(height: 1),
          PerfilOpcion(
            icon: Icons.history,
            title: 'Historial de Servicios',
            onTap: () => context.push('/servicios/historico'),
          ),
          const Divider(height: 1),
          PerfilOpcion(
            icon: Icons.assignment_outlined,
            title: 'Parte diario',
            onTap: () => context.push('/partes-diarios'),
          ),
        ],
      ),
    );
  }
}
