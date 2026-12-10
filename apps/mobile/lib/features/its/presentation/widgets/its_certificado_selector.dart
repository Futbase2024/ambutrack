import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../cubit/its_vehiculo_cubit.dart';

/// Foto del certificado de la ITS (cámara o galería). Si ya hay uno guardado, se indica y se puede sustituir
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
    final ImageSource? origen = await showModalBottomSheet<ImageSource>(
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
      final XFile? archivo = await ImagePicker().pickImage(source: origen, maxWidth: 2400, imageQuality: 80);
      if (archivo == null) {
        return;
      }
      onChanged(ItsAdjunto(bytes: await archivo.readAsBytes(), nombre: archivo.name));
    } catch (e) {
      debugPrint('❌ [ItsCertificadoSelector] No se pudo leer la imagen: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final ItsAdjunto? a = adjunto;
    final bool hay = a != null || tieneGuardado;
    final String texto = a != null
        ? a.nombre
        : (tieneGuardado ? 'Certificado guardado · tocar para sustituir' : 'Adjuntar foto del certificado');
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
                  tooltip: 'Quitar foto',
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

/// Hoja para elegir cámara o galería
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
              onTap: () => Navigator.of(context).pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined, color: AppColors.primary),
              title: const Text('Elegir de la galería'),
              onTap: () => Navigator.of(context).pop(ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
  }
}
