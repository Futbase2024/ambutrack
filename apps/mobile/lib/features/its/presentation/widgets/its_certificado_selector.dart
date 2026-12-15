import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../cubit/its_vehiculo_cubit.dart';

/// Origen del certificado que elige el usuario
enum _OrigenCertificado { camara, galeria, pdf }

/// Certificado de la ITS: foto (cámara o galería) o PDF. Si ya hay uno guardado, se indica y se puede sustituir
class ItsCertificadoSelector extends StatelessWidget {
  const ItsCertificadoSelector({
    super.key,
    required this.adjunto,
    required this.tieneGuardado,
    required this.onChanged,
    this.enabled = true,
  });

  final ItsAdjunto? adjunto;

  /// true si la ITS ya tiene un certificado subido
  final bool tieneGuardado;
  final ValueChanged<ItsAdjunto?> onChanged;
  final bool enabled;

  Future<void> _elegir(BuildContext context) async {
    final _OrigenCertificado? origen = await showModalBottomSheet<_OrigenCertificado>(
      context: context,
      useRootNavigator: true,
      backgroundColor: AppColors.surfaceCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => const _OrigenSheet(),
    );
    if (origen == null) {
      return;
    }
    try {
      final ItsAdjunto? elegido = origen == _OrigenCertificado.pdf ? await _elegirPdf() : await _elegirFoto(origen);
      if (elegido != null) {
        onChanged(elegido);
      }
    } catch (e) {
      debugPrint('❌ [ItsCertificadoSelector] No se pudo leer el certificado: $e');
      if (context.mounted) {
        await showProfessionalResultDialog(
          context,
          title: 'No se ha podido adjuntar',
          message: 'No se ha podido leer el certificado elegido. Inténtalo de nuevo.',
          icon: Icons.error_outline,
          iconColor: AppColors.error,
        );
      }
    }
  }

  Future<ItsAdjunto?> _elegirFoto(_OrigenCertificado origen) async {
    final ImageSource fuente = origen == _OrigenCertificado.camara ? ImageSource.camera : ImageSource.gallery;
    final XFile? archivo = await ImagePicker().pickImage(source: fuente, maxWidth: 2400, imageQuality: 80);
    if (archivo == null) {
      return null;
    }
    return ItsAdjunto(bytes: await archivo.readAsBytes(), nombre: archivo.name);
  }

  Future<ItsAdjunto?> _elegirPdf() async {
    final PlatformFile? archivo = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const <String>['pdf'],
    );
    if (archivo == null) {
      return null;
    }
    final String nombre = archivo.name.toLowerCase().endsWith('.pdf') ? archivo.name : '${archivo.name}.pdf';
    return ItsAdjunto(bytes: await archivo.readAsBytes(), nombre: nombre);
  }

  @override
  Widget build(BuildContext context) {
    final ItsAdjunto? a = adjunto;
    final bool hay = a != null || tieneGuardado;
    final String texto = a != null
        ? a.nombre
        : (tieneGuardado ? 'Certificado guardado · tocar para sustituir' : 'Adjuntar certificado (foto o PDF)');
    return Material(
      color: hay ? AppColors.secondarySoft : AppColors.surfaceSubtle,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: enabled ? () => _elegir(context) : null,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
          child: Row(
            children: <Widget>[
              Icon(
                hay ? Icons.check_circle_outline : Icons.upload_file_outlined,
                color: hay ? AppColors.secondary : AppColors.primary,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(texto, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.bodySmall),
              ),
              if (a != null)
                IconButton(
                  onPressed: enabled ? () => onChanged(null) : null,
                  tooltip: 'Quitar certificado',
                  icon: const Icon(Icons.close_rounded, color: AppColors.onSurfaceMuted),
                )
              else
                const SizedBox(height: 48),
            ],
          ),
        ),
      ),
    );
  }
}

/// Hoja para elegir cámara, galería o PDF
class _OrigenSheet extends StatelessWidget {
  const _OrigenSheet();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined, color: AppColors.primary),
              title: const Text('Hacer foto'),
              onTap: () => Navigator.of(context).pop(_OrigenCertificado.camara),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined, color: AppColors.primary),
              title: const Text('Elegir de la galería'),
              onTap: () => Navigator.of(context).pop(_OrigenCertificado.galeria),
            ),
            ListTile(
              leading: const Icon(Icons.picture_as_pdf_outlined, color: AppColors.primary),
              title: const Text('Elegir un PDF'),
              onTap: () => Navigator.of(context).pop(_OrigenCertificado.pdf),
            ),
          ],
        ),
      ),
    );
  }
}
