import 'dart:async';

import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/utils/storage_documento.dart';
import 'package:ambutrack_web/core/utils/storage_subida.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

/// Campo compacto para adjuntar un documento (JPG, PNG o PDF de hasta 10 MB).
///
/// No sube nada: devuelve el archivo elegido con [onSeleccionado] y el
/// formulario lo sube con `StorageSubida.subir` al guardar. Si ya hay un
/// documento guardado ([urlExistente]) permite verlo y quitarlo.
class ArchivoAdjuntoField extends StatelessWidget {
  const ArchivoAdjuntoField({
    required this.archivoNuevo,
    required this.urlExistente,
    required this.onSeleccionado,
    required this.onQuitar,
    this.enabled = true,
    super.key,
  });

  final PlatformFile? archivoNuevo;
  final String? urlExistente;
  final ValueChanged<PlatformFile> onSeleccionado;
  final VoidCallback onQuitar;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final String? url = urlExistente;
    final bool tieneArchivo = archivoNuevo != null || url != null;
    final String nombre = archivoNuevo?.name ?? (url != null ? StorageSubida.nombreDesdeUrl(url) : '');
    final int? tamano = archivoNuevo?.size;

    return Container(
      height: 36,
      padding: const EdgeInsets.only(left: 10, right: 4),
      decoration: BoxDecoration(
        color: tieneArchivo ? AppColors.primary.withValues(alpha: 0.04) : Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: tieneArchivo ? AppColors.primary.withValues(alpha: 0.4) : AppColors.gray300),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            tieneArchivo ? Icons.insert_drive_file_outlined : Icons.attachment,
            size: 16,
            color: tieneArchivo ? AppColors.primary : AppColors.gray500,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              tieneArchivo ? nombre : 'Sin archivo (JPG, PNG o PDF, máx. 10 MB)',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, color: tieneArchivo ? AppColors.gray900 : AppColors.gray400),
            ),
          ),
          if (tamano != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                '${(tamano / 1024).round()} KB',
                style: const TextStyle(fontSize: 12, color: AppColors.gray500),
              ),
            ),
          if (archivoNuevo == null && url != null)
            _AccionArchivo(
              icon: Icons.visibility_outlined,
              tooltip: 'Ver documento',
              color: AppColors.info,
              onPressed: () => unawaited(StorageDocumento.abrir(url)),
            ),
          if (tieneArchivo)
            _AccionArchivo(
              icon: Icons.close,
              tooltip: 'Quitar archivo',
              color: AppColors.error,
              onPressed: enabled ? onQuitar : null,
            ),
          TextButton.icon(
            onPressed: enabled ? () => _seleccionar(context) : null,
            icon: const Icon(Icons.upload_file, size: 16),
            label: Text(tieneArchivo ? 'Cambiar' : 'Seleccionar'),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
              visualDensity: VisualDensity.compact,
              textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _seleccionar(BuildContext context) async {
    try {
      final FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: StorageSubida.extensiones,
        withData: true, // necesario en web para tener los bytes
      );
      if (result == null || result.files.isEmpty) {
        return;
      }
      final PlatformFile file = result.files.first;
      if (file.size > StorageSubida.maxBytes) {
        if (context.mounted) {
          await showResultDialog(
            context: context,
            title: 'Archivo demasiado grande',
            message: 'El archivo no debe superar los 10 MB.',
            type: ResultType.warning,
          );
        }
        return;
      }
      debugPrint('📎 ArchivoAdjuntoField: seleccionado ${file.name}');
      onSeleccionado(file);
    } catch (e) {
      debugPrint('❌ ArchivoAdjuntoField: error al seleccionar archivo: $e');
      if (context.mounted) {
        await showResultDialog(
          context: context,
          title: 'Error al seleccionar archivo',
          message: 'No se pudo seleccionar el archivo.',
          details: e.toString(),
          type: ResultType.error,
        );
      }
    }
  }
}

class _AccionArchivo extends StatelessWidget {
  const _AccionArchivo({required this.icon, required this.tooltip, required this.color, this.onPressed});

  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(icon, size: 16),
      color: color,
      tooltip: tooltip,
      onPressed: onPressed,
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
    );
  }
}
