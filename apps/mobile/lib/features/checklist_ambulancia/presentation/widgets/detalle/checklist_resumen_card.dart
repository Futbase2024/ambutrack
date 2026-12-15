import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../../../domain/services/checklist_detalle.dart';
import '../../../domain/services/checklist_resumen.dart';
import 'checklist_donut.dart';

const List<FontFeature> _tabular = <FontFeature>[FontFeature.tabularFigures()];

/// Resumen: fecha, autor, vehículo · km, leyenda y gráfico circular
class ChecklistResumenCard extends StatelessWidget {
  const ChecklistResumenCard({super.key, required this.checklist, this.matricula});

  final ChecklistVehiculoEntity checklist;
  final String? matricula;

  @override
  Widget build(BuildContext context) {
    final ChecklistConteo conteo = ChecklistDetalle.conteo(checklist.items);
    final String km = '${NumberFormat.decimalPattern('es').format(checklist.kilometraje.round())} km';
    final String? m = matricula;

    return AppTarjeta(
      radio: 16,
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '${ChecklistResumen.fechaHora(checklist.fechaRealizacion)} · ${checklist.tipo.nombre}',
                  style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted, fontFeatures: _tabular),
                ),
                const SizedBox(height: 2),
                Text(
                  checklist.realizadoPorNombre.toUpperCase(),
                  style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface),
                ),
                const SizedBox(height: 2),
                Text(
                  m == null ? km : '$m · $km',
                  style: AppTextStyles.body.copyWith(
                    fontWeight: FontWeight.w400,
                    color: AppColors.onSurfaceMuted,
                    fontFeatures: _tabular,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: <Widget>[
                    _Leyenda(color: AppColors.success, texto: '${conteo.ok} OK'),
                    _Leyenda(color: AppColors.warning, texto: '${conteo.faltas} Falta'),
                    _Leyenda(color: AppColors.emergency, texto: '${conteo.danados} Dañado'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          ChecklistDonut(conteo: conteo, porcentajeOk: ChecklistResumen.porcentajeOk(checklist)),
        ],
      ),
    );
  }
}

/// Punto de color + recuento
class _Leyenda extends StatelessWidget {
  const _Leyenda({required this.color, required this.texto});

  final Color color;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(texto, style: AppTextStyles.caption.copyWith(color: AppColors.onSurface, fontFeatures: _tabular)),
      ],
    );
  }
}
