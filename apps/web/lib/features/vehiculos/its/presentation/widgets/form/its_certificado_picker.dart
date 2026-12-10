import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/cubit/its_edicion_cubit.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

/// Selector del certificado de la ITS (PDF o imagen, máx. 10 MB)
class ItsCertificadoPicker extends StatelessWidget {
  const ItsCertificadoPicker({
    required this.certificado,
    required this.tieneGuardado,
    required this.onChanged,
    super.key,
  });

  /// Fichero elegido pendiente de subir
  final ItsCertificadoNuevo? certificado;

  /// Ya hay un certificado guardado en este registro
  final bool tieneGuardado;
  final ValueChanged<ItsCertificadoNuevo?> onChanged;

  static const int _maxBytes = 10 * 1024 * 1024;

  Future<void> _elegir(BuildContext context) async {
    final FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: <String>['pdf', 'jpg', 'jpeg', 'png'],
      withData: true,
    );
    final PlatformFile? file = result?.files.firstOrNull;
    if (file == null || file.bytes == null) {
      return;
    }
    if (file.size > _maxBytes) {
      if (context.mounted) {
        await showResultDialog(
          context: context,
          title: 'Archivo demasiado grande',
          message: 'El certificado no puede superar los 10 MB.',
          type: ResultType.warning,
        );
      }
      return;
    }
    onChanged(ItsCertificadoNuevo(bytes: file.bytes!, nombre: file.name));
  }

  String get _texto {
    final ItsCertificadoNuevo? c = certificado;
    if (c != null) {
      return c.nombre;
    }
    return tieneGuardado ? 'Certificado adjunto (se sustituirá si eliges otro)' : 'Sin certificado adjunto';
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Icon(
          certificado != null || tieneGuardado ? Icons.picture_as_pdf_outlined : Icons.description_outlined,
          size: 18,
          color: certificado != null || tieneGuardado ? AppColors.primary : AppColors.gray400,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            _texto,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, color: AppColors.gray800),
          ),
        ),
        if (certificado != null)
          IconButton(
            tooltip: 'Quitar el fichero elegido',
            onPressed: () => onChanged(null),
            icon: const Icon(Icons.close, size: 16, color: AppColors.gray500),
          ),
        OutlinedButton.icon(
          onPressed: () => _elegir(context),
          icon: const Icon(Icons.upload_file, size: 16),
          label: const Text('Adjuntar'),
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 34)),
        ),
      ],
    );
  }
}
