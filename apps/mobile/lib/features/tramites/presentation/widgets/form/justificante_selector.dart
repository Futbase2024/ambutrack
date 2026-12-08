import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../bloc/ausencias_event.dart';

/// Zona para adjuntar el justificante (foto con la cámara o de la galería)
class JustificanteSelector extends StatelessWidget {
  const JustificanteSelector({
    super.key,
    required this.adjunto,
    required this.onChanged,
    this.enabled = true,
  });

  final JustificanteAdjunto? adjunto;
  final ValueChanged<JustificanteAdjunto?> onChanged;
  final bool enabled;

  Future<void> _elegir(BuildContext context) async {
    final ImageSource? origen = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppColors.surfaceCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (BuildContext ctx) => const _OrigenSheet(),
    );
    if (origen == null) return;
    try {
      final XFile? archivo = await ImagePicker().pickImage(source: origen, maxWidth: 2000, imageQuality: 75);
      if (archivo == null) return;
      onChanged(JustificanteAdjunto(bytes: await archivo.readAsBytes(), nombre: archivo.name));
    } catch (e) {
      debugPrint('❌ JustificanteSelector: no se pudo leer la imagen ($e)');
    }
  }

  @override
  Widget build(BuildContext context) {
    final JustificanteAdjunto? a = adjunto;
    if (a != null) {
      return _Adjuntado(nombre: a.nombre, onQuitar: enabled ? () => onChanged(null) : null);
    }
    return CustomPaint(
      painter: const _BordeDiscontinuo(),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? () => _elegir(context) : null,
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: 88,
            width: double.infinity,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                const Icon(Icons.upload_file_outlined, color: AppColors.primary),
                const SizedBox(height: 6),
                Text('Adjuntar documento o foto', style: AppTextStyles.bodySmall.copyWith(color: AppColors.primary)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Archivo ya elegido, con botón para quitarlo
class _Adjuntado extends StatelessWidget {
  const _Adjuntado({required this.nombre, required this.onQuitar});

  final String nombre;
  final VoidCallback? onQuitar;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
      decoration: BoxDecoration(
        color: AppColors.secondarySoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.secondary.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.check_circle_outline, color: AppColors.secondary, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              nombre,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurface),
            ),
          ),
          IconButton(
            onPressed: onQuitar,
            tooltip: 'Quitar justificante',
            icon: const Icon(Icons.close_rounded, color: AppColors.onSurfaceMuted),
          ),
        ],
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

/// Borde discontinuo redondeado (zona de subida)
class _BordeDiscontinuo extends CustomPainter {
  const _BordeDiscontinuo();

  @override
  void paint(Canvas canvas, Size size) {
    final Paint pincel = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final Path borde = Path()
      ..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(12)));
    for (final PathMetric m in borde.computeMetrics()) {
      for (double d = 0; d < m.length; d += 10) {
        canvas.drawPath(m.extractPath(d, d + 5), pincel);
      }
    }
  }

  @override
  bool shouldRepaint(_BordeDiscontinuo oldDelegate) => false;
}
