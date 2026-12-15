import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';

/// "Registro de movimientos": qué entró o salió del almacén, hacia dónde y cuándo
class RfMovimientosSeccion extends StatelessWidget {
  const RfMovimientosSeccion({super.key, required this.movimientos});

  final List<MovimientoAlmacenEntity> movimientos;

  @override
  Widget build(BuildContext context) {
    return JefaturaSeccion(
      titulo: 'Registro de movimientos',
      icono: Icons.swap_vert_rounded,
      child: movimientos.isEmpty
          ? const JefaturaVacio('Todavía no hay movimientos registrados.')
          : Column(children: <Widget>[for (final MovimientoAlmacenEntity m in movimientos) _FilaMovimiento(m)]),
    );
  }
}

class _FilaMovimiento extends StatelessWidget {
  const _FilaMovimiento(this.movimiento);

  final MovimientoAlmacenEntity movimiento;

  String get _titulo {
    final MovimientoAlmacenEntity m = movimiento;
    final String? destino = m.vehiculoIndicativo ?? m.vehiculoMatricula;
    return destino == null ? m.productoNombre : '${m.productoNombre} → $destino';
  }

  String get _detalle {
    final MovimientoAlmacenEntity m = movimiento;
    return <String>[if (m.lote != null) 'Lote ${m.lote}', fechaCorta(m.fecha)].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final bool sale = movimiento.saleDelAlmacen;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(_titulo, style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurface)),
                Text(_detalle, style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${sale ? '-' : '+'}${movimiento.cantidad} uds',
            style: AppTextStyles.bodySmall.copyWith(
              color: sale ? AppColors.error : AppColors.success,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
