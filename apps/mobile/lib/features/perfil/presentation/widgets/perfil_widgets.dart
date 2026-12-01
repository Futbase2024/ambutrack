import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_sizes.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/rol_label.dart';

/// Cabecera del perfil: avatar, nombre, email y rol
class PerfilCabecera extends StatelessWidget {
  const PerfilCabecera({required this.user, super.key});

  final UserEntity user;

  @override
  Widget build(BuildContext context) {
    final String? rol = rolLabel(user.rol);
    return Center(
      child: Column(
        children: <Widget>[
          CircleAvatar(
            radius: 50,
            backgroundColor: AppColors.primary,
            backgroundImage: user.avatarUrl != null ? NetworkImage(user.avatarUrl!) : null,
            child: user.avatarUrl == null
                ? Text(
                    _getInitials(user.nombreCompleto ?? user.email),
                    style: AppTextStyles.display.copyWith(
                      fontSize: 32,
                      fontWeight: FontWeight.w400,
                      color: Colors.white,
                    ),
                  )
                : null,
          ),
          const SizedBox(height: AppSizes.spacingMedium),
          Text(
            user.nombreCompleto ?? 'Usuario',
            style: AppTextStyles.headline.copyWith(fontSize: 24, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSizes.spacingSmall),
          Text(user.email, style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondaryLight)),
          if (rol != null) ...<Widget>[
            const SizedBox(height: AppSizes.spacingSmall),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
              ),
              child: Text(
                rol.toUpperCase(),
                style: AppTextStyles.caption.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold),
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

/// Tarjeta con la información básica del usuario
class PerfilInfoCard extends StatelessWidget {
  const PerfilInfoCard({required this.user, super.key});

  final UserEntity user;

  @override
  Widget build(BuildContext context) {
    final String? rol = rolLabel(user.rol);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.paddingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Información', style: AppTextStyles.titleSmall.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: AppSizes.spacingMedium),
            PerfilInfoRow(icon: Icons.email, label: 'Email', value: user.email),
            if (user.nombreCompleto != null) ...<Widget>[
              const SizedBox(height: 12),
              PerfilInfoRow(icon: Icons.person, label: 'Nombre', value: user.nombreCompleto!),
            ],
            if (rol != null) ...<Widget>[
              const SizedBox(height: 12),
              PerfilInfoRow(icon: Icons.badge, label: 'Rol', value: rol),
            ],
            const SizedBox(height: 12),
            PerfilInfoRow(icon: Icons.fingerprint, label: 'ID', value: user.id.substring(0, 8)),
          ],
        ),
      ),
    );
  }
}

/// Fila icono + etiqueta + valor
class PerfilInfoRow extends StatelessWidget {
  const PerfilInfoRow({
    required this.icon,
    required this.label,
    required this.value,
    super.key,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Icon(icon, size: 20, color: AppColors.textSecondaryLight),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                label,
                style: AppTextStyles.caption.copyWith(
                  fontWeight: FontWeight.w400,
                  color: AppColors.textSecondaryLight,
                ),
              ),
              const SizedBox(height: 2),
              Text(value, style: AppTextStyles.subtitle.copyWith(fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ],
    );
  }
}

/// Opción navegable del perfil (ListTile con chevron)
class PerfilOpcion extends StatelessWidget {
  const PerfilOpcion({
    required this.icon,
    required this.title,
    required this.onTap,
    this.textColor,
    super.key,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      minTileHeight: 56,
      leading: Icon(icon, color: textColor),
      title: Text(
        title,
        style: AppTextStyles.subtitle.copyWith(fontWeight: FontWeight.w400, color: textColor ?? AppColors.gray900),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}
