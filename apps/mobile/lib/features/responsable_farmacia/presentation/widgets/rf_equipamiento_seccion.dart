import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';

/// Resumen de la dotación (sin documentos) y los elementos con problemas
///
/// Con [onLinea], cada elemento con aviso abre sus lotes (reponer, devolver, baja).
class RfEquipamientoSeccion extends StatelessWidget {
  const RfEquipamientoSeccion({super.key, required this.dotacion, this.onLinea});

  final List<StockVehiculoEntity> dotacion;
  final ValueChanged<StockVehiculoEntity>? onLinea;

  static const Set<String> _problemas = <String>{'falta', 'caducado', 'proximo'};

  @override
  Widget build(BuildContext context) {
    final List<StockVehiculoEntity> equipo = dotacion
        .where((StockVehiculoEntity l) => !l.esDocumento && !l.excluido)
        .toList();
    final List<StockVehiculoEntity> conProblema = equipo
        .where((StockVehiculoEntity l) => _problemas.contains(l.estadoDotacion))
        .toList();
    return JefaturaSeccion(
      titulo: 'Equipamiento asignado',
      icono: Icons.medical_services_outlined,
      child: equipo.isEmpty
          ? const JefaturaVacio('El vehículo no tiene dotación registrada.')
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '${equipo.length} elementos · '
                  '${conProblema.isEmpty ? 'todo en regla' : '${conProblema.length} con avisos'}',
                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted),
                ),
                const SizedBox(height: 8),
                for (final StockVehiculoEntity l in conProblema)
                  _FilaEquipo(linea: l, onTap: onLinea == null ? null : () => onLinea!(l)),
              ],
            ),
    );
  }
}

class _FilaEquipo extends StatelessWidget {
  const _FilaEquipo({required this.linea, this.onTap});

  final StockVehiculoEntity linea;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final String estado = linea.estadoDotacion ?? '';
    final Color color = estado == 'proximo' ? AppColors.warning : AppColors.error;
    final String texto = switch (estado) {
      'falta' => 'Falta',
      'caducado' => 'Caducado',
      _ => 'Caduca pronto',
    };
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: <Widget>[
            Icon(Icons.circle, size: 8, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                linea.productoNombre ?? linea.nombreComercial ?? 'Elemento',
                style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurface),
              ),
            ),
            Text(
              texto,
              style: AppTextStyles.caption.copyWith(color: color, fontWeight: FontWeight.w600),
            ),
            if (onTap != null) const Icon(Icons.chevron_right, size: 20, color: AppColors.onSurfaceMuted),
          ],
        ),
      ),
    );
  }
}
