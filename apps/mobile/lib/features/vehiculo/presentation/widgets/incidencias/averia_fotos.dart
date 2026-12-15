import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../bloc/incidencias/incidencias_event.dart';

/// Hasta 3 fotos de la avería: botón "Añadir" + miniaturas con quitar
class AveriaFotosSelector extends StatelessWidget {
  const AveriaFotosSelector({super.key, required this.fotos, required this.onChanged, this.enabled = true});

  static const int maximo = 3;

  final List<FotoAveria> fotos;
  final ValueChanged<List<FotoAveria>> onChanged;
  final bool enabled;

  Future<void> _anadir(BuildContext context) async {
    final ImageSource? origen = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppColors.surfaceCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (BuildContext ctx) => const _OrigenFotoSheet(),
    );
    if (origen == null) return;
    try {
      final XFile? archivo = await ImagePicker().pickImage(source: origen, maxWidth: 1600, imageQuality: 70);
      if (archivo == null) return;
      final FotoAveria foto = FotoAveria(bytes: await archivo.readAsBytes(), nombre: archivo.name);
      onChanged(<FotoAveria>[...fotos, foto]);
    } catch (e) {
      debugPrint('⚠️ [AveriaFotos] No se pudo obtener la foto: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        for (int i = 0; i < maximo; i++) ...<Widget>[
          if (i > 0) const SizedBox(width: 12),
          Expanded(
            child: AspectRatio(
              aspectRatio: 1,
              child: i < fotos.length
                  ? _Miniatura(
                      foto: fotos[i],
                      onQuitar: enabled ? () => onChanged(<FotoAveria>[...fotos]..removeAt(i)) : null,
                    )
                  : i == fotos.length
                      ? _BotonAnadir(onTap: enabled ? () => _anadir(context) : null)
                      : const _HuecoVacio(),
            ),
          ),
        ],
      ],
    );
  }
}

class _BotonAnadir extends StatelessWidget {
  const _BotonAnadir({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radio = BorderRadius.circular(12);
    return Material(
      color: AppColors.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: radio,
        side: BorderSide(color: AppColors.primary.withValues(alpha: 0.4), width: 2),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: radio,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            const Icon(Icons.photo_camera_outlined, size: 26, color: AppColors.primary),
            const SizedBox(height: 4),
            Text('Añadir', style: AppTextStyles.caption.copyWith(color: AppColors.primary)),
          ],
        ),
      ),
    );
  }
}

class _HuecoVacio extends StatelessWidget {
  const _HuecoVacio();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outline),
      ),
      child: const Center(child: Icon(Icons.image_outlined, size: 24, color: AppColors.onSurfaceMuted)),
    );
  }
}

class _Miniatura extends StatelessWidget {
  const _Miniatura({required this.foto, required this.onQuitar});

  final FotoAveria foto;
  final VoidCallback? onQuitar;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.memory(foto.bytes, fit: BoxFit.cover, gaplessPlayback: true),
        ),
        if (onQuitar != null)
          Positioned(
            top: 4,
            right: 4,
            child: Material(
              color: AppColors.gray900.withValues(alpha: 0.6),
              shape: const CircleBorder(),
              child: InkWell(
                onTap: onQuitar,
                customBorder: const CircleBorder(),
                child: const Padding(
                  padding: EdgeInsets.all(6),
                  child: Icon(Icons.close, size: 16, color: Colors.white),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Hoja inferior: hacer foto o elegir de la galería
class _OrigenFotoSheet extends StatelessWidget {
  const _OrigenFotoSheet();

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
