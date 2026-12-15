import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_typography.dart';
import 'package:ambutrack_web/features/home/presentation/bloc/panel_operativo/panel_operativo_datos.dart';
import 'package:ambutrack_web/features/home/presentation/widgets/panel/panel_card.dart';
import 'package:material_ui/material_ui.dart';

/// Altura máxima de una barra del gráfico
const double _kAlturaBarra = 128;

/// Gráfico de barras apiladas: servicios programados y urgentes por tramo de 2 h
class ServiciosPorHoraCard extends StatelessWidget {
  const ServiciosPorHoraCard({required this.tramos, required this.ahora, super.key});

  final List<ServiciosTramo> tramos;
  final DateTime ahora;

  @override
  Widget build(BuildContext context) {
    final int maximo = tramos.fold<int>(0, (int m, ServiciosTramo t) => t.total > m ? t.total : m);
    // Tramo actual: el que contiene la hora de ahora (solo dentro del horario del gráfico)
    final int? actual =
        tramos.where((ServiciosTramo t) => ahora.hour >= t.hora && ahora.hour < t.hora + 2).firstOrNull?.hora;
    return PanelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const PanelCardHeader(
            title: 'Servicios por hora del día',
            subtitle: 'Distribución horaria de traslados programados y urgentes (06:00–24:00)',
            trailing: _Leyenda(),
          ),
          const SizedBox(height: 24),
          Container(
            height: _kAlturaBarra + 32,
            padding: const EdgeInsets.only(bottom: 8),
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.outline))),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                for (final ServiciosTramo t in tramos)
                  Expanded(child: _Barra(tramo: t, maximo: maximo, destacada: t.hora == actual)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              for (final ServiciosTramo t in tramos)
                Expanded(
                  child: Text(
                    '${t.hora.toString().padLeft(2, '0')}:00',
                    textAlign: TextAlign.center,
                    style: AppTypography.monoSm.copyWith(
                      color: t.hora == actual ? AppColors.primary : AppColors.onSurfaceMuted,
                      fontWeight: t.hora == actual ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Leyenda extends StatelessWidget {
  const _Leyenda();

  @override
  Widget build(BuildContext context) {
    return const Wrap(
      spacing: 16,
      children: <Widget>[
        _LeyendaItem(color: AppColors.primary, label: 'Programados'),
        _LeyendaItem(color: AppColors.secondary, label: 'Urgentes'),
      ],
    );
  }
}

class _LeyendaItem extends StatelessWidget {
  const _LeyendaItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
        ),
        const SizedBox(width: 6),
        Text(label, style: AppTypography.label.copyWith(color: AppColors.onSurface)),
      ],
    );
  }
}

class _Barra extends StatelessWidget {
  const _Barra({required this.tramo, required this.maximo, required this.destacada});

  final ServiciosTramo tramo;
  final int maximo;
  final bool destacada;

  double _altura(int n) => maximo == 0 ? 0 : _kAlturaBarra * n / maximo;

  @override
  Widget build(BuildContext context) {
    const Radius r = Radius.circular(6);
    return Tooltip(
      message: 'Programados: ${tramo.programados}\nUrgentes: ${tramo.urgentes}',
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: <Widget>[
          Text(
            '${tramo.total}',
            style: AppTypography.label.copyWith(
              color: destacada ? AppColors.primary : AppColors.onSurfaceMuted,
              fontWeight: destacada ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 36),
            child: Column(
              children: <Widget>[
                if (tramo.urgentes > 0)
                  Container(
                    width: double.infinity,
                    height: _altura(tramo.urgentes),
                    decoration: BoxDecoration(
                      color: AppColors.secondary,
                      borderRadius: tramo.programados > 0
                          ? const BorderRadius.vertical(top: r)
                          : const BorderRadius.all(r),
                    ),
                  ),
                if (tramo.urgentes > 0 && tramo.programados > 0) const SizedBox(height: 2),
                if (tramo.programados > 0)
                  Container(
                    width: double.infinity,
                    height: _altura(tramo.programados),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: tramo.urgentes > 0
                          ? const BorderRadius.vertical(bottom: r)
                          : const BorderRadius.all(r),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
