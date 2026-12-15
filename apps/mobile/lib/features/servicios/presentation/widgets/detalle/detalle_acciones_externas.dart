import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/widgets/dialogs/dialogs.dart';

/// Llamar por teléfono y abrir la navegación GPS desde el detalle
class DetalleAccionesExternas {
  const DetalleAccionesExternas._();

  static Future<void> llamar(BuildContext context, String telefono) {
    final String limpio = telefono.replaceAll(RegExp(r'[^0-9+]'), '');
    return _abrir(context, Uri(scheme: 'tel', path: limpio), 'No se pudo abrir el marcador de teléfono.');
  }

  /// Abre Google Maps (app o web) con la ruta hasta la dirección
  static Future<void> navegar(BuildContext context, String direccion) {
    final Uri uri = Uri.https('www.google.com', '/maps/dir/', <String, String>{
      'api': '1',
      'destination': direccion,
      'travelmode': 'driving',
    });
    return _abrir(context, uri, 'No se pudo abrir la aplicación de mapas.');
  }

  static Future<void> _abrir(BuildContext context, Uri uri, String error) async {
    bool ok = false;
    try {
      ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('⚠️ [DetalleAccionesExternas] $uri: $e');
    }
    if (!ok && context.mounted) {
      await showProfessionalResultDialog(
        context,
        title: 'No disponible',
        message: error,
        icon: Icons.error_outline,
        iconColor: AppColors.error,
      );
    }
  }
}
