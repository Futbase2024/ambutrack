import 'dart:typed_data';

import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

/// Logo elegido en el formulario (aún sin subir)
class LogoSeleccionado {
  const LogoSeleccionado({required this.bytes, required this.extension});

  final Uint8List bytes;
  final String extension;
}

/// Selección y validación del archivo de logo
abstract final class EmpresaLogoArchivo {
  /// Tamaño máximo (igual que el límite del bucket)
  static const int maxBytes = 1024 * 1024;

  static const List<String> extensiones = <String>['png', 'jpg', 'jpeg'];

  /// Abre el selector. Devuelve null si se cancela; lanza [FormatException] si no es válido.
  static Future<LogoSeleccionado?> elegir() async {
    final FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: extensiones,
      withData: true,
    );
    final PlatformFile? file = (result == null || result.files.isEmpty) ? null : result.files.first;
    if (file == null || file.bytes == null) {
      return null;
    }
    final String ext = (file.extension ?? file.name.split('.').last).toLowerCase();
    if (!extensiones.contains(ext)) {
      throw const FormatException('El logo debe ser una imagen PNG o JPG.');
    }
    if (file.bytes!.length > maxBytes) {
      throw const FormatException('El logo no puede superar 1 MB. Reduce la imagen e inténtalo de nuevo.');
    }
    return LogoSeleccionado(bytes: file.bytes!, extension: ext);
  }
}

/// Vista previa del logo con botones Subir / Quitar
class EmpresaLogoPicker extends StatelessWidget {
  const EmpresaLogoPicker({
    required this.logoUrl,
    required this.nuevo,
    required this.onElegir,
    required this.onQuitar,
    super.key,
  });

  /// Logo guardado actualmente (null si no hay o se va a quitar)
  final String? logoUrl;

  /// Logo nuevo pendiente de guardar
  final LogoSeleccionado? nuevo;
  final VoidCallback onElegir;
  final VoidCallback? onQuitar;

  @override
  Widget build(BuildContext context) {
    final bool hayLogo = nuevo != null || logoUrl != null;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        EmpresaLogoPreview(logoUrl: logoUrl, bytes: nuevo?.bytes, width: 200, height: 72),
        const SizedBox(width: AppSizes.spacing),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Wrap(
                spacing: AppSizes.spacingSmall,
                runSpacing: AppSizes.spacingSmall,
                children: <Widget>[
                  FilledButton.icon(
                    onPressed: onElegir,
                    icon: const Icon(Icons.upload_outlined, size: 18),
                    label: Text(hayLogo ? 'Cambiar logo' : 'Subir logo'),
                    style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
                  ),
                  if (hayLogo)
                    OutlinedButton.icon(
                      onPressed: onQuitar,
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: const Text('Quitar'),
                      style: OutlinedButton.styleFrom(foregroundColor: AppColors.error),
                    ),
                ],
              ),
              const SizedBox(height: AppSizes.spacingSmall),
              const Text(
                'PNG o JPG · máx. 1 MB · horizontal y con fondo transparente (≈600 px de ancho).\n'
                'Sustituye al nombre de la empresa en la cabecera de los partes diarios.',
                style: TextStyle(fontSize: 12, color: AppColors.gray500, height: 1.4),
              ),
              if (nuevo != null) ...<Widget>[
                const SizedBox(height: 4),
                const Text(
                  'Nuevo logo pendiente de guardar',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.warning),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Recuadro con el logo (bytes locales o URL) o un marcador "Sin logo"
class EmpresaLogoPreview extends StatelessWidget {
  const EmpresaLogoPreview({this.logoUrl, this.bytes, this.width = 160, this.height = 60, super.key});

  final String? logoUrl;
  final Uint8List? bytes;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    const Widget sinLogo = Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.image_outlined, color: AppColors.gray400),
          Text('Sin logo', style: TextStyle(fontSize: 11, color: AppColors.gray400)),
        ],
      ),
    );
    Widget contenido = sinLogo;
    if (bytes != null) {
      contenido = Image.memory(bytes!, fit: BoxFit.contain);
    } else if (logoUrl != null) {
      contenido = Image.network(
        logoUrl!,
        fit: BoxFit.contain,
        errorBuilder: (BuildContext _, Object __, StackTrace? ___) =>
            const Center(child: Icon(Icons.broken_image_outlined, color: AppColors.error)),
      );
    }
    return Container(
      width: width,
      height: height,
      padding: const EdgeInsets.all(AppSizes.spacingSmall),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
        border: Border.all(color: AppColors.gray300),
      ),
      child: contenido,
    );
  }
}
