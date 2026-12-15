import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/utils/error_mapper.dart';
import '../../../../../core/widgets/dialogs/dialogs.dart';
import 'caducidad_dialog_parts.dart';

/// Diálogo para registrar una incidencia de caducidad
///
/// Características:
/// - barrierDismissible: false (lo fija quien lo abre)
/// - Título pre-rellenado con el nombre del producto
/// - Validaciones de título y descripción
class RegistrarIncidenciaDialog extends StatefulWidget {
  const RegistrarIncidenciaDialog({
    super.key,
    required this.productoNombre,
    required this.onRegistrar,
  });

  final String productoNombre;
  final Future<void> Function(String titulo, String descripcion) onRegistrar;

  @override
  State<RegistrarIncidenciaDialog> createState() => _RegistrarIncidenciaDialogState();
}

class _RegistrarIncidenciaDialogState extends State<RegistrarIncidenciaDialog> {
  final _formKey = GlobalKey<FormState>();
  final _tituloController = TextEditingController();
  final _descripcionController = TextEditingController();
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    // Pre-rellenar título con nombre del producto
    _tituloController.text = 'Caducidad: ${widget.productoNombre}';
  }

  @override
  void dispose() {
    _tituloController.dispose();
    _descripcionController.dispose();
    super.dispose();
  }

  Future<void> _onRegistrar() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isProcessing = true);

    try {
      final String titulo = _tituloController.text.trim();
      final String descripcion = _descripcionController.text.trim();

      await widget.onRegistrar(titulo, descripcion);

      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      debugPrint('❌ Error al registrar incidencia: $e');
      if (!mounted) return;
      setState(() => _isProcessing = false);
      await showProfessionalResultDialog(
        context,
        title: 'Error',
        message: ErrorMapper.mensaje(e, accion: 'registrar la incidencia'),
        icon: Icons.error_outline,
        iconColor: AppColors.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return CaducidadDialogShell(
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const CaducidadDialogHeader(
              icon: Icons.report_problem_outlined,
              color: AppColors.error,
              title: 'Registrar Incidencia',
            ),
            const SizedBox(height: 20),
            const CaducidadDialogLabel('Título'),
            TextFormField(
              controller: _tituloController,
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.next,
              decoration: caducidadInputDecoration(hintText: 'Título de la incidencia', prefixIcon: Icons.title),
              validator: _validarTitulo,
            ),
            const SizedBox(height: 20),
            const CaducidadDialogLabel('Descripción'),
            TextFormField(
              controller: _descripcionController,
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
              maxLines: 4,
              decoration: caducidadInputDecoration(
                hintText: 'Describa la incidencia (ej: producto caducado desde hace 3 días, '
                    'requiere reposición urgente)',
              ),
              validator: _validarDescripcion,
            ),
            const SizedBox(height: AppSizes.spacingLarge),
            const _NotaInformativa(),
            const SizedBox(height: AppSizes.spacingLarge),
            CaducidadDialogBotones(
              isProcessing: _isProcessing,
              confirmLabel: 'Registrar',
              color: AppColors.error,
              cancelResult: false,
              onConfirm: _onRegistrar,
            ),
          ],
        ),
      ),
    );
  }

  String? _validarTitulo(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Ingrese el título';
    }
    if (value.trim().length < 5) {
      return 'Título debe tener al menos 5 caracteres';
    }
    return null;
  }

  String? _validarDescripcion(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Ingrese la descripción';
    }
    if (value.trim().length < 20) {
      return 'Descripción debe tener al menos 20 caracteres';
    }
    return null;
  }
}

/// Nota informativa sobre el destino de la incidencia
class _NotaInformativa extends StatelessWidget {
  const _NotaInformativa();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.info.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
        border: Border.all(color: AppColors.info.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, size: 20, color: AppColors.info),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'La incidencia será enviada a los gestores de flota',
              style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w400, color: AppColors.gray700),
            ),
          ),
        ],
      ),
    );
  }
}
