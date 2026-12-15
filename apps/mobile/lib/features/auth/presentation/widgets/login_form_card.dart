import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/forms/app_labeled_field.dart';

/// Formulario DNI + clave de 6 dígitos (diseño Stitch: etiquetas encima, sin tarjeta)
class LoginFormCard extends StatefulWidget {
  const LoginFormCard({
    required this.formKey,
    required this.dniController,
    required this.passwordController,
    required this.passwordFocus,
    required this.isLoading,
    required this.onSubmit,
    required this.onOlvideClave,
    this.recordarDni,
    this.onRecordarDniChanged,
    super.key,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController dniController;
  final TextEditingController passwordController;
  final FocusNode passwordFocus;
  final bool isLoading;
  final VoidCallback onSubmit;
  final VoidCallback onOlvideClave;

  /// null = no se muestra la casilla (modo compartido)
  final bool? recordarDni;
  final ValueChanged<bool>? onRecordarDniChanged;

  @override
  State<LoginFormCard> createState() => _LoginFormCardState();
}

class _LoginFormCardState extends State<LoginFormCard> {
  bool _obscure = true;

  static String? _validarDni(String? value) {
    if (value == null || value.isEmpty) {
      return 'Por favor ingresa tu DNI';
    }
    final String dni = value.toUpperCase();
    if (dni.length != 9) {
      return 'El DNI debe tener 8 dígitos y 1 letra';
    }
    if (!RegExp(r'^\d{8}[A-Z]$').hasMatch(dni)) {
      return 'Formato inválido (ej: 12345678Z)';
    }
    return null;
  }

  static String? _validarClave(String? value) {
    if (value == null || value.isEmpty) {
      return 'Por favor ingresa tu clave';
    }
    if (value.length != 6) {
      return 'La clave debe tener exactamente 6 dígitos';
    }
    if (!RegExp(r'^\d+$').hasMatch(value)) {
      return 'La clave solo puede contener números';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: widget.formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          AppLabeledField(
            label: 'DNI',
            child: TextFormField(
              controller: widget.dniController,
              enabled: !widget.isLoading,
              textCapitalization: TextCapitalization.characters,
              textInputAction: TextInputAction.next,
              autofillHints: const <String>[AutofillHints.username],
              onFieldSubmitted: (_) => widget.passwordFocus.requestFocus(),
              maxLength: 9,
              style: const TextStyle(fontSize: 16),
              decoration: const InputDecoration(hintText: '12345678Z', counterText: ''),
              validator: _validarDni,
            ),
          ),
          const SizedBox(height: 16),
          AppLabeledField(
            label: 'Clave (6 dígitos)',
            child: TextFormField(
              controller: widget.passwordController,
              focusNode: widget.passwordFocus,
              enabled: !widget.isLoading,
              obscureText: _obscure,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              autofillHints: const <String>[AutofillHints.password],
              maxLength: 6,
              onFieldSubmitted: (_) => widget.onSubmit(),
              style: const TextStyle(fontSize: 16, letterSpacing: 4),
              decoration: InputDecoration(
                hintText: '••••••',
                counterText: '',
                suffixIcon: IconButton(
                  tooltip: _obscure ? 'Mostrar clave' : 'Ocultar clave',
                  color: AppColors.onSurfaceMuted,
                  icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              validator: _validarClave,
            ),
          ),
          if (widget.recordarDni != null)
            CheckboxListTile(
              value: widget.recordarDni,
              onChanged: widget.isLoading ? null : (bool? v) => widget.onRecordarDniChanged?.call(v ?? false),
              title: const Text('Recordar mi DNI', style: TextStyle(fontSize: 15, color: AppColors.onSurface)),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
              activeColor: AppColors.primary,
            )
          else
            const SizedBox(height: 8),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: widget.isLoading ? null : widget.onSubmit,
            child: widget.isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Text('Entrar'),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: widget.isLoading ? null : widget.onOlvideClave,
            child: const Text('¿Problemas para acceder?'),
          ),
        ],
      ),
    );
  }
}
