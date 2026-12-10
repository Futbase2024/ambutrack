import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_typography.dart';
import 'package:ambutrack_web/features/home/presentation/bloc/panel_operativo/panel_operativo_datos.dart';
import 'package:ambutrack_web/features/home/presentation/widgets/panel/panel_card.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Fila de 4 KPI del panel operativo (4, 2 o 1 columnas según el ancho)
class PanelKpiRow extends StatelessWidget {
  const PanelKpiRow({required this.kpis, super.key});

  final PanelKpis kpis;

  List<Widget> _tarjetas(BuildContext context) {
    final int? variacion = kpis.variacionVsAyer;
    return <Widget>[
      PanelKpiCard(
        label: 'Servicios de hoy',
        value: '${kpis.serviciosHoy}',
        icon: Icons.medical_services_outlined,
        color: AppColors.primary,
        background: AppColors.primarySoft,
        pill: variacion == null
            ? null
            : PanelPill(
                text: '${variacion >= 0 ? '+' : ''}$variacion% vs ayer',
                color: variacion >= 0 ? AppColors.success : AppColors.error,
                background: variacion >= 0 ? AppColors.successSoft : AppColors.errorSoft,
              ),
        detalle: '${kpis.programados} prog. · ${kpis.urgentes} urg.',
        onTap: () => context.go('/servicios/planificar'),
      ),
      PanelKpiCard(
        label: 'En curso ahora',
        value: '${kpis.enCurso}',
        icon: Icons.local_shipping_outlined,
        color: AppColors.info,
        background: AppColors.infoSoft,
        pill: PanelPill(text: '${kpis.enRuta} en ruta', color: AppColors.info, background: AppColors.infoSoft),
        detalle: '${kpis.enDestino} en destino',
        onTap: () => context.go('/servicios/estado'),
      ),
      PanelKpiCard(
        label: 'Flota disponible',
        value: '${kpis.flotaDisponible} / ${kpis.flotaTotal}',
        icon: Icons.airport_shuttle_outlined,
        color: AppColors.secondary,
        background: AppColors.secondarySoft,
        pill: PanelPill(
          text: '${kpis.porcentajeFlotaLibre}% libre',
          color: AppColors.success,
          background: AppColors.successSoft,
        ),
        detalle: '${kpis.flotaTaller} en taller · ${kpis.flotaBaja} baja',
        onTap: () => context.go('/vehiculos'),
      ),
      PanelKpiCard(
        label: 'Incidencias activas',
        value: '${kpis.incidenciasAbiertas}',
        icon: Icons.report_problem_outlined,
        color: AppColors.error,
        background: AppColors.errorSoft,
        pill: PanelPill(
          text: '${kpis.incidenciasAlta} prioridad alta',
          color: kpis.incidenciasAlta > 0 ? AppColors.error : AppColors.inactive,
          background: kpis.incidenciasAlta > 0 ? AppColors.errorSoft : AppColors.surfaceSubtle,
        ),
        detalle: '${kpis.incidenciasMedia} medias · ${kpis.incidenciasBaja} bajas',
        onTap: () => context.go('/administracion/incidencias'),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> tarjetas = _tarjetas(context);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) {
        final int columnas = c.maxWidth >= 1100 ? 4 : (c.maxWidth >= 600 ? 2 : 1);
        return Column(
          children: <Widget>[
            for (int i = 0; i < tarjetas.length; i += columnas) ...<Widget>[
              if (i > 0) const SizedBox(height: 16),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (int j = i; j < i + columnas && j < tarjetas.length; j++) ...<Widget>[
                      if (j > i) const SizedBox(width: 16),
                      Expanded(child: tarjetas[j]),
                    ],
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// Tarjeta KPI: etiqueta, valor grande, icono en cuadro suave y pie con badge + detalle
class PanelKpiCard extends StatelessWidget {
  const PanelKpiCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.background,
    required this.detalle,
    this.pill,
    this.onTap,
    super.key,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Color background;
  final String detalle;
  final PanelPill? pill;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: onTap == null ? MouseCursor.defer : SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: PanelCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(label, style: AppTypography.label),
                        const SizedBox(height: 4),
                        Text(value, style: AppTypography.kpiValue),
                      ],
                    ),
                  ),
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(10)),
                    child: Icon(icon, size: 20, color: color),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  if (pill != null) pill!,
                  Text(detalle, style: AppTypography.tableCell.copyWith(color: AppColors.onSurfaceMuted)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
