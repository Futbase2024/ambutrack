import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form.dart';
import 'package:ambutrack_web/features/personal/data/services/acceso_personal_service.dart';
import 'package:ambutrack_web/features/personal/presentation/widgets/form/personal_form_data.dart';
import 'package:ambutrack_web/features/personal/presentation/widgets/form/personal_form_fields.dart';
import 'package:material_ui/material_ui.dart';

/// Sección "Acceso" del formulario de Personal.
///
/// El usuario es el DNI. La clave crea la cuenta (si no existe) o la cambia;
/// vacía = no tocarla. La cuenta se gestiona con la Edge Function `admin-users`.
class PersonalFormAcceso extends StatelessWidget {
  const PersonalFormAcceso({required this.data, required this.onChanged, super.key});

  final PersonalFormData data;

  /// Notifica cambios para que el diálogo se reconstruya
  final VoidCallback onChanged;

  static const int _claveMinima = 6;

  String? _validarClave(String? value) {
    final String clave = value ?? '';
    if (clave.isEmpty) {
      return null;
    }
    if (!data.activo) {
      return 'Ya no trabaja en la empresa: reactívala para darle acceso';
    }
    if (clave.length < _claveMinima) {
      return 'Mínimo $_claveMinima caracteres';
    }
    if (data.dni.text.trim().isEmpty) {
      return 'Para dar acceso, rellena el DNI';
    }
    if (!data.tieneAcceso && data.email.text.trim().isEmpty) {
      return 'Para crear el acceso, rellena el email';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const GestionFormSection(title: 'Acceso'),
        GestionFormColumns(
          children: <Widget>[
            GestionFormRow(
              label: 'Usuario (DNI)',
              child: ValueListenableBuilder<TextEditingValue>(
                valueListenable: data.dni,
                builder: (BuildContext context, TextEditingValue dni, Widget? _) {
                  final String valor = dni.text.trim().toUpperCase();
                  return GestionFormReadOnly(value: valor.isEmpty ? 'Rellena el DNI' : valor);
                },
              ),
            ),
            GestionFormRow(
              label: 'Estado',
              child: GestionFormReadOnly(
                value: data.tieneAcceso ? 'Con acceso a la app' : 'Sin acceso (pon una clave para crearlo)',
              ),
            ),
          ],
        ),
        GestionFormColumns(
          children: <Widget>[
            GestionFormRow(
              label: data.tieneAcceso ? 'Nueva clave' : 'Clave',
              child: PersonalPasswordField(
                controller: data.clave,
                hint: data.tieneAcceso ? 'Vacío = no cambiarla' : 'Vacío = sin acceso',
                validator: _validarClave,
              ),
            ),
            if (data.tieneAcceso)
              const SizedBox.shrink()
            else
              GestionFormRow(
                label: 'Rol',
                child: GestionDropdownField<String>(
                  value: data.rolAcceso,
                  options: AccesoPersonalService.rolesAsignables.entries
                      .map((MapEntry<String, String> r) => GestionOption<String>(r.key, r.value))
                      .toList(),
                  onChanged: (String? v) {
                    data.rolAcceso = v ?? AccesoPersonalService.rolPorDefecto;
                    onChanged();
                  },
                ),
              ),
          ],
        ),
      ],
    );
  }
}
