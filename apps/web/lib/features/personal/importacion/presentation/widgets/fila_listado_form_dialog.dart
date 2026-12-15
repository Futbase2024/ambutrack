import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/core/widgets/buttons/app_button.dart';
import 'package:ambutrack_web/core/widgets/forms/app_text_field.dart';
import 'package:flutter/material.dart';

/// Corrige los datos de una fila del listado antes de importarla.
/// Devuelve la fila corregida o null si se cancela.
Future<FilaListadoPersonal?> mostrarFilaListadoFormDialog(BuildContext context, FilaListadoPersonal fila) {
  return showDialog<FilaListadoPersonal>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext _) => FilaListadoFormDialog(fila: fila),
  );
}

/// Formulario de corrección de una fila del listado
class FilaListadoFormDialog extends StatefulWidget {
  const FilaListadoFormDialog({required this.fila, super.key});

  final FilaListadoPersonal fila;

  @override
  State<FilaListadoFormDialog> createState() => _FilaListadoFormDialogState();
}

class _FilaListadoFormDialogState extends State<FilaListadoFormDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _c = <String, TextEditingController>{
    'nombre': TextEditingController(text: widget.fila.nombre),
    'apellidos': TextEditingController(text: widget.fila.apellidos),
    'dni': TextEditingController(text: widget.fila.dni),
    'nass': TextEditingController(text: widget.fila.nass),
    'direccion': TextEditingController(text: widget.fila.direccion),
    'cp': TextEditingController(text: widget.fila.codigoPostal),
    'poblacion': TextEditingController(text: widget.fila.poblacion),
    'tel1': TextEditingController(text: widget.fila.telefono1),
    'tel2': TextEditingController(text: widget.fila.telefono2),
    'email': TextEditingController(text: widget.fila.email),
  };

  @override
  void dispose() {
    for (final TextEditingController c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  String _v(String clave) => _c[clave]!.text.trim();

  void _guardar() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    Navigator.of(context).pop(
      widget.fila.copyWith(
        nombre: _v('nombre').toUpperCase(),
        apellidos: _v('apellidos').toUpperCase(),
        dni: _v('dni').toUpperCase(),
        nass: _v('nass'),
        direccion: _v('direccion'),
        codigoPostal: _v('cp'),
        poblacion: _v('poblacion').toUpperCase(),
        telefono1: _v('tel1'),
        telefono2: _v('tel2'),
        email: _v('email'),
      ),
    );
  }

  String? _obligatorio(String? v) => (v == null || v.trim().isEmpty) ? 'Obligatorio' : null;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusLarge)),
      child: SafeArea(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.paddingXl),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    'Corregir fila${widget.fila.codigo.isEmpty ? '' : ' (código ${widget.fila.codigo})'}',
                    style: const TextStyle(
                      fontSize: AppSizes.fontLarge,
                      fontWeight: FontWeight.w700,
                      color: AppColors.gray900,
                    ),
                  ),
                  const SizedBox(height: AppSizes.spacingLarge),
                  _Par(
                    a: AppTextField(
                      controller: _c['nombre']!,
                      label: 'Nombre *',
                      validator: _obligatorio,
                      textInputAction: TextInputAction.next,
                    ),
                    b: AppTextField(
                      controller: _c['apellidos']!,
                      label: 'Apellidos *',
                      validator: _obligatorio,
                      textInputAction: TextInputAction.next,
                    ),
                  ),
                  _Par(
                    a: AppTextField(controller: _c['dni']!, label: 'DNI', textInputAction: TextInputAction.next),
                    b: AppTextField(controller: _c['nass']!, label: 'NASS', textInputAction: TextInputAction.next),
                  ),
                  AppTextField(
                    controller: _c['direccion']!,
                    label: 'Dirección',
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: AppSizes.spacingMedium),
                  _Par(
                    a: AppTextField(controller: _c['cp']!, label: 'C.P.', textInputAction: TextInputAction.next),
                    b: AppTextField(
                      controller: _c['poblacion']!,
                      label: 'Población',
                      textInputAction: TextInputAction.next,
                    ),
                  ),
                  _Par(
                    a: AppTextField(
                      controller: _c['tel1']!,
                      label: 'Teléfono 1',
                      textInputAction: TextInputAction.next,
                    ),
                    b: AppTextField(
                      controller: _c['tel2']!,
                      label: 'Teléfono 2',
                      textInputAction: TextInputAction.next,
                    ),
                  ),
                  AppTextField(
                    controller: _c['email']!,
                    label: 'E-mail',
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _guardar(),
                  ),
                  const SizedBox(height: AppSizes.spacingXl),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: <Widget>[
                      AppButton(
                        label: 'Cancelar',
                        variant: AppButtonVariant.outline,
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      const SizedBox(width: AppSizes.spacingSmall),
                      AppButton(label: 'Aplicar', icon: Icons.save, onPressed: _guardar),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Dos campos en la misma línea
class _Par extends StatelessWidget {
  const _Par({required this.a, required this.b});

  final Widget a;
  final Widget b;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.spacingMedium),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(child: a),
          const SizedBox(width: AppSizes.spacingMedium),
          Expanded(child: b),
        ],
      ),
    );
  }
}
