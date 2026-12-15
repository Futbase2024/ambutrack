import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/usuarios/presentation/widgets/form/usuario_form_data.dart';
import 'package:material_ui/material_ui.dart';

/// Selección múltiple de roles adicionales (multirol). Solo la ve el administrador.
///
/// Excluye el rol principal ya elegido: los permisos efectivos son la unión de ambos.
class UsuarioRolesAdicionalesField extends StatelessWidget {
  const UsuarioRolesAdicionalesField({
    required this.data,
    required this.roles,
    required this.onChanged,
    super.key,
  });

  final UsuarioFormData data;

  /// Nombres de rol disponibles (tabla `roles`)
  final List<String> roles;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final List<String> disponibles = roles.where((String r) => r != data.rol).toList();
    if (disponibles.isEmpty) {
      return const SizedBox.shrink();
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: <Widget>[
        for (final String rol in disponibles)
          FilterChip(
            label: Text(UsuarioFormValidators.rolLabel(rol)),
            selected: data.rolesAdicionales.contains(rol),
            showCheckmark: true,
            checkmarkColor: AppColors.primary,
            selectedColor: AppColors.primary.withValues(alpha: 0.12),
            side: BorderSide(
              color: data.rolesAdicionales.contains(rol) ? AppColors.primary : AppColors.gray300,
            ),
            labelStyle: TextStyle(
              fontSize: 13,
              color: data.rolesAdicionales.contains(rol) ? AppColors.primary : AppColors.gray700,
              fontWeight: data.rolesAdicionales.contains(rol) ? FontWeight.w600 : FontWeight.w400,
            ),
            onSelected: (bool seleccionado) {
              if (seleccionado) {
                data.rolesAdicionales.add(rol);
              } else {
                data.rolesAdicionales.remove(rol);
              }
              onChanged();
            },
          ),
      ],
    );
  }
}
