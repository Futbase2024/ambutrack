import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../../app/flavors.dart';
import '../../../../core/theme/app_colors.dart';

/// Versión real de la app (pubspec) para el pie del login.
///
/// Producción: `v1.0.0 (3)`. Desarrollo: `v1.0.0 (3) - DEV`.
class AppVersionLabel extends StatelessWidget {
  const AppVersionLabel({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PackageInfo>(
      future: PackageInfo.fromPlatform(),
      builder: (BuildContext context, AsyncSnapshot<PackageInfo> snapshot) {
        final PackageInfo? info = snapshot.data;
        if (info == null) {
          return const SizedBox(height: 16);
        }
        final String sufijo = F.isDev ? ' - DEV' : '';
        return Text(
          'v${info.version} (${info.buildNumber})$sufijo',
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.onSurfaceMuted),
        );
      },
    );
  }
}
