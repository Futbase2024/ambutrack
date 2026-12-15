import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_typography.dart';
import 'package:ambutrack_web/features/home/presentation/bloc/panel_operativo/panel_operativo_datos.dart';
import 'package:ambutrack_web/features/home/presentation/widgets/panel/panel_card.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Cobertura del cuadrante de hoy por franja (puestos programados / requeridos)
class CoberturaCuadranteCard extends StatelessWidget {
  const CoberturaCuadranteCard({required this.cobertura, super.key});

  final List<CoberturaFranja> cobertura;

  @override
  Widget build(BuildContext context) {
    return PanelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          PanelCardHeader(
            title: 'Cuadrante de hoy',
            subtitle: 'Cobertura por franja horaria',
            trailing: PanelLink(label: 'Ajustar', onTap: () => context.go('/cuadrante/visual')),
          ),
          const SizedBox(height: 16),
          if (cobertura.isEmpty)
            Text(
              'No hay dotaciones activas configuradas',
              style: AppTypography.tableCell.copyWith(color: AppColors.onSurfaceMuted),
            )
          else
            for (int i = 0; i < cobertura.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(height: 16),
              _FranjaBarra(franja: cobertura[i]),
            ],
        ],
      ),
    );
  }
}

class _FranjaBarra extends StatelessWidget {
  const _FranjaBarra({required this.franja});

  final CoberturaFranja franja;

  /// Verde si está cubierta (≥ 100 %), ámbar ≥ 85 %, rojo por debajo
  Color get _color {
    final int p = franja.porcentaje;
    if (p >= 100) {
      return AppColors.success;
    }
    return p >= 85 ? AppColors.warning : AppColors.error;
  }

  @override
  Widget build(BuildContext context) {
    final TipoTurno f = franja.franja;
    final double progreso = franja.requerido == 0 ? 1 : (franja.programado / franja.requerido).clamp(0, 1).toDouble();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                '${f.nombre} (${f.horaInicio}–${f.horaFin})',
                style: AppTypography.tableCell.copyWith(fontWeight: FontWeight.w500),
              ),
            ),
            Text(
              franja.requerido == 0
                  ? 'Sin puestos'
                  : '${franja.programado} / ${franja.requerido} · ${franja.porcentaje}%',
              style: AppTypography.label.copyWith(color: _color, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: progreso,
            minHeight: 8,
            color: _color,
            backgroundColor: AppColors.surfaceSubtle,
          ),
        ),
      ],
    );
  }
}
