import 'package:ambutrack_web/core/auth/enums/user_role.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_typography.dart';
import 'package:ambutrack_web/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:ambutrack_web/features/auth/presentation/bloc/auth_event.dart';
import 'package:ambutrack_web/features/auth/presentation/bloc/auth_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Avatar con iniciales, nombre (en mayúsculas) y rol + menú de usuario
class TopBarUsuario extends StatelessWidget {
  const TopBarUsuario({this.compacto = false, super.key});

  /// Solo avatar (pantallas estrechas)
  final bool compacto;

  static String _iniciales(String nombre) {
    final List<String> p = nombre.trim().split(RegExp(r'\s+')).where((String s) => s.isNotEmpty).toList();
    if (p.isEmpty) {
      return '?';
    }
    return (p.length == 1 ? p.first.substring(0, 1) : '${p[0][0]}${p[1][0]}').toUpperCase();
  }

  void _onSelected(BuildContext context, String v) {
    if (v == '/logout') {
      context.read<AuthBloc>().add(const AuthLogoutRequested());
      context.go('/login');
    } else {
      context.go(v);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (BuildContext context, AuthState state) {
        final String nombre = state is AuthAuthenticated
            ? (state.user.displayName ?? state.user.email.split('@').first)
            : 'Usuario';
        final String email = state is AuthAuthenticated ? state.user.email : '';
        final String rol = state is AuthAuthenticated ? UserRole.fromString(state.user.rol).label : '';
        return PopupMenuButton<String>(
          tooltip: nombre,
          offset: const Offset(0, 48),
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: const BorderSide(color: AppColors.outline),
          ),
          onSelected: (String v) => _onSelected(context, v),
          itemBuilder: (BuildContext _) => <PopupMenuEntry<String>>[
            PopupMenuItem<String>(
              enabled: false,
              height: 44,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(nombre.toUpperCase(), style: AppTypography.tableCell.copyWith(fontWeight: FontWeight.w600)),
                  Text(email, style: AppTypography.label),
                ],
              ),
            ),
            const PopupMenuDivider(height: 1),
            const _UserMenuItem(value: '/perfil', icon: Icons.person_outline, label: 'Mi perfil'),
            const _UserMenuItem(value: '/configuracion', icon: Icons.settings_outlined, label: 'Configuración'),
            const PopupMenuDivider(height: 1),
            const _UserMenuItem(value: '/logout', icon: Icons.logout, label: 'Cerrar sesión', danger: true),
          ],
          child: _UsuarioResumen(
            iniciales: _iniciales(nombre),
            nombre: nombre.toUpperCase(),
            rol: rol,
            compacto: compacto,
          ),
        );
      },
    );
  }
}

class _UsuarioResumen extends StatelessWidget {
  const _UsuarioResumen({
    required this.iniciales,
    required this.nombre,
    required this.rol,
    required this.compacto,
  });

  final String iniciales;
  final String nombre;
  final String rol;
  final bool compacto;

  @override
  Widget build(BuildContext context) {
    final Widget avatar = Container(
      width: 36,
      height: 36,
      alignment: Alignment.center,
      decoration: const BoxDecoration(color: AppColors.primarySoft, shape: BoxShape.circle),
      child: Text(
        iniciales,
        style: AppTypography.tableCell.copyWith(fontWeight: FontWeight.w600, color: AppColors.primary),
      ),
    );
    if (compacto) {
      return avatar;
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        avatar,
        const SizedBox(width: 10),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 220),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                nombre,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.tableCell.copyWith(fontWeight: FontWeight.w600),
              ),
              if (rol.isNotEmpty) Text(rol, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTypography.label),
            ],
          ),
        ),
      ],
    );
  }
}

class _UserMenuItem extends PopupMenuItem<String> {
  const _UserMenuItem({
    required String super.value,
    required this.icon,
    required this.label,
    this.danger = false,
  }) : super(height: 38, child: null);

  final IconData icon;
  final String label;
  final bool danger;

  @override
  Widget? get child => Row(
        children: <Widget>[
          Icon(icon, size: 18, color: danger ? AppColors.error : AppColors.onSurfaceMuted),
          const SizedBox(width: 10),
          Text(label, style: AppTypography.tableCell.copyWith(color: danger ? AppColors.error : AppColors.onSurface)),
        ],
      );
}
