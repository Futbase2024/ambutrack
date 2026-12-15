import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/widgets/loading/app_skeleton.dart';

/// Desplegable de tipos de ausencia (sin "Vacaciones": tiene su propio formulario)
class TipoAusenciaSelector extends StatelessWidget {
  const TipoAusenciaSelector({
    super.key,
    required this.tipos,
    required this.seleccionado,
    required this.onChanged,
    this.cargando = false,
    this.enabled = true,
  });

  final List<TipoAusenciaEntity> tipos;
  final TipoAusenciaEntity? seleccionado;
  final ValueChanged<TipoAusenciaEntity> onChanged;
  final bool cargando;
  final bool enabled;

  /// Tipos que se piden desde este formulario
  static List<TipoAusenciaEntity> seleccionables(List<TipoAusenciaEntity> tipos) =>
      tipos.where((TipoAusenciaEntity t) => t.activo && t.nombre.toLowerCase() != 'vacaciones').toList();

  @override
  Widget build(BuildContext context) {
    if (tipos.isEmpty && cargando) return const AppSkeleton(height: 52, radius: 10);
    final TipoAusenciaEntity? actual = seleccionado;
    return DropdownButtonFormField<String>(
      initialValue: actual?.id,
      isExpanded: true,
      hint: Text('Selecciona el tipo', style: AppTextStyles.body.copyWith(color: AppColors.onSurfaceMuted)),
      icon: const Icon(Icons.expand_more_rounded, color: AppColors.onSurfaceMuted),
      borderRadius: BorderRadius.circular(12),
      items: <DropdownMenuItem<String>>[
        for (final TipoAusenciaEntity t in tipos)
          DropdownMenuItem<String>(
            value: t.id,
            child: Text(t.nombre, style: AppTextStyles.body.copyWith(color: AppColors.onSurface)),
          ),
      ],
      onChanged: enabled
          ? (String? id) {
              for (final TipoAusenciaEntity t in tipos) {
                if (t.id == id) onChanged(t);
              }
            }
          : null,
    );
  }
}
