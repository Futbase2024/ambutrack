import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../../features/auth/presentation/bloc/auth_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/rol_label.dart';
import '../dialogs/logout_flow.dart';

/// Drawer de navegación del layout principal (solo en Home)
class MainLayoutDrawer extends StatelessWidget {
  const MainLayoutDrawer({required this.currentLocation, super.key});

  final String currentLocation;

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: BlocBuilder<AuthBloc, AuthState>(
        builder: (context, state) {
          if (state is! AuthAuthenticated) {
            return const SizedBox.shrink();
          }

          return ListView(
            padding: EdgeInsets.zero,
            children: <Widget>[
              // Header con datos del usuario
              _DrawerHeader(user: state.user),
              // Navegación
              _DrawerItem(
                icon: AppIcons.dashboard,
                title: 'Dashboard',
                route: '/',
                isSelected: currentLocation == '/',
              ),
              _DrawerItem(
                icon: AppIcons.schedule,
                title: 'Registro Horario',
                route: '/registro-horario',
                isSelected: currentLocation == '/registro-horario',
              ),
              // Checklist Ambulancia ahora está dentro de "Mi Vehículo"
              _DrawerItem(
                icon: AppIcons.assignment,
                title: 'Parte diario',
                route: '/partes-diarios',
                isSelected: currentLocation == '/partes-diarios',
              ),
              _DrawerItem(
                icon: AppIcons.warningAmber,
                title: 'Reportar incidencia',
                route: '/vehiculo/reportar-incidencia',
                isSelected: currentLocation == '/vehiculo/reportar-incidencia',
              ),
              const Divider(),
              _DrawerItem(
                icon: AppIcons.person,
                title: 'Mi Perfil',
                route: '/perfil',
                isSelected: currentLocation == '/perfil',
              ),
              const Divider(),
              // Logout
              ListTile(
                minTileHeight: 56,
                leading: const Icon(AppIcons.logout, color: AppColors.error),
                title: Text(
                  'Cerrar Sesión',
                  style: AppTextStyles.subtitle.copyWith(fontWeight: FontWeight.w400, color: AppColors.error),
                ),
                onTap: () {
                  Navigator.pop(context); // Cerrar drawer
                  iniciarLogout(context);
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Cabecera del drawer con avatar, nombre, email y rol
class _DrawerHeader extends StatelessWidget {
  const _DrawerHeader({required this.user});

  final UserEntity user;

  @override
  Widget build(BuildContext context) {
    final String? rol = rolLabel(user.rol);
    return UserAccountsDrawerHeader(
      decoration: const BoxDecoration(color: AppColors.primary),
      currentAccountPicture: CircleAvatar(
        backgroundColor: Colors.white,
        backgroundImage: user.avatarUrl != null ? NetworkImage(user.avatarUrl!) : null,
        child: user.avatarUrl == null
            ? Text(
                _getInitials(user.nombreCompleto ?? user.email),
                style: AppTextStyles.headline.copyWith(fontSize: 24, color: AppColors.primary),
              )
            : null,
      ),
      accountName: Text(
        user.nombreCompleto ?? 'Usuario',
        style: AppTextStyles.subtitle.copyWith(fontWeight: FontWeight.bold, color: Colors.white),
      ),
      accountEmail: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(user.email),
          if (rol != null) ...<Widget>[
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                rol.toUpperCase(),
                style: AppTextStyles.overline.copyWith(fontSize: 10, color: Colors.white, letterSpacing: 0),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _getInitials(String name) {
    final parts = name.trim().split(' ');
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }
}

/// Elemento de navegación del drawer
class _DrawerItem extends StatelessWidget {
  const _DrawerItem({
    required this.icon,
    required this.title,
    required this.route,
    required this.isSelected,
  });

  final IconData icon;
  final String title;
  final String route;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      minTileHeight: 56,
      leading: Icon(icon, color: isSelected ? AppColors.primary : null),
      title: Text(
        title,
        style: AppTextStyles.subtitle.copyWith(
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          color: isSelected ? AppColors.primary : AppColors.gray900,
        ),
      ),
      selected: isSelected,
      selectedTileColor: AppColors.primary.withValues(alpha: 0.1),
      onTap: () {
        Navigator.pop(context); // Cerrar drawer
        context.go(route);
      },
    );
  }
}
