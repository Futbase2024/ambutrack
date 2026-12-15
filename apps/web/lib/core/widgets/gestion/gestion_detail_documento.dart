import 'dart:async';

import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/utils/storage_documento.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_detail_panel.dart';
import 'package:material_ui/material_ui.dart';

/// Campo de panel de detalle con un enlace "Ver documento" (abre la URL firmada).
///
/// Si [url] está vacía se muestra el campo sin valor.
class GestionDetailDocumento extends StatelessWidget {
  const GestionDetailDocumento({required this.label, required this.url, super.key});

  final String label;
  final String? url;

  @override
  Widget build(BuildContext context) {
    final String? u = url;
    if (u == null || u.trim().isEmpty) {
      return GestionDetailField(label: label);
    }
    return GestionDetailField(
      label: label,
      child: Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: () => unawaited(StorageDocumento.abrir(u)),
          icon: const Icon(Icons.open_in_new, size: 14),
          label: const Text('Ver documento', style: TextStyle(fontSize: 12.5)),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.primary,
            padding: EdgeInsets.zero,
            minimumSize: const Size(0, 24),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ),
      ),
    );
  }
}
