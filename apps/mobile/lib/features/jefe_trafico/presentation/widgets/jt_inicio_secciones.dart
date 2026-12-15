import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/jefatura/jefatura_comunes.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';
import '../../../servicios/presentation/widgets/traslado_formato.dart';
import '../../routes/jt_rutas.dart';
import '../utils/jt_formato.dart';
import '../utils/jt_resumen_dia.dart';

/// Traslados de hoy por grupo de estado
class JtIndicadoresDia extends StatelessWidget {
  const JtIndicadoresDia({super.key, required this.resumen});

  final JtResumenDia resumen;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        for (final GrupoTraslado g in GrupoTraslado.values) ...<Widget>[
          if (g != GrupoTraslado.values.first) const SizedBox(width: 8),
          Expanded(
            child: JefaturaKpi(
              valor: resumen.conteos[g] ?? 0,
              etiqueta: g.etiqueta,
              color: g.color,
              onTap: () => context.go(JtRutas.traslados),
            ),
          ),
        ],
      ],
    );
  }
}

/// Avisos operativos: sin asignar, incidencias abiertas y vehículos en servicio
class JtIndicadoresOperativos extends StatelessWidget {
  const JtIndicadoresOperativos({super.key, required this.resumen});

  final JtResumenDia resumen;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: JefaturaKpi(
            valor: resumen.sinAsignar,
            etiqueta: 'Sin asignar',
            color: resumen.sinAsignar > 0 ? AppColors.warning : AppColors.success,
            onTap: () => context.go(JtRutas.traslados),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: JefaturaKpi(
            valor: resumen.incidencias.length,
            etiqueta: 'Incidencias',
            color: resumen.incidencias.isEmpty ? AppColors.success : AppColors.error,
            onTap: () => context.go(JtRutas.incidencias),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: JefaturaKpi(
            valor: resumen.vehiculosEnServicio,
            etiqueta: 'En servicio',
            color: AppColors.primary,
            onTap: () => context.go(JtRutas.flota),
          ),
        ),
      ],
    );
  }
}

/// Próximos traslados por iniciar
class JtProximosSeccion extends StatelessWidget {
  const JtProximosSeccion({super.key, required this.resumen});

  final JtResumenDia resumen;

  @override
  Widget build(BuildContext context) {
    return JefaturaSeccion(
      titulo: 'Próximos traslados',
      icono: Icons.schedule_rounded,
      accion: TextButton(onPressed: () => context.go(JtRutas.traslados), child: const Text('Ver todos')),
      child: resumen.proximos.isEmpty
          ? const JefaturaVacio('No quedan traslados por iniciar hoy.')
          : Column(
              children: <Widget>[
                for (final TrasladoEntity t in resumen.proximos)
                  _FilaProximo(traslado: t, vehiculo: vehiculoTraslado(t, resumen.etiquetas)),
              ],
            ),
    );
  }
}

class _FilaProximo extends StatelessWidget {
  const _FilaProximo({required this.traslado, required this.vehiculo});

  final TrasladoEntity traslado;
  final String vehiculo;

  @override
  Widget build(BuildContext context) {
    final bool sinRecursos = traslado.idVehiculo == null || traslado.idPersonalConductor == null;
    return InkWell(
      onTap: () => context.push<void>(JtRutas.traslado(traslado.id)),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: <Widget>[
            SizedBox(
              width: 52,
              child: Text(
                TrasladoFormato.hora(traslado),
                style: AppTextStyles.subtitle.copyWith(color: AppColors.primary),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    pacienteTraslado(traslado),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurface, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    sinRecursos ? 'Pendiente de asignar' : vehiculo,
                    style: AppTextStyles.caption.copyWith(
                      color: sinRecursos ? AppColors.warning : AppColors.onSurfaceMuted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.onSurfaceMuted),
          ],
        ),
      ),
    );
  }
}

/// Incidencias de servicio sin resolver (las 3 más antiguas)
class JtIncidenciasResumen extends StatelessWidget {
  const JtIncidenciasResumen({super.key, required this.incidencias});

  final List<IncidenciaTrasladoEntity> incidencias;

  @override
  Widget build(BuildContext context) {
    return JefaturaSeccion(
      titulo: 'Incidencias de servicio',
      icono: Icons.report_gmailerrorred_rounded,
      color: AppColors.error,
      accion: TextButton(onPressed: () => context.go(JtRutas.incidencias), child: const Text('Gestionar')),
      child: incidencias.isEmpty
          ? const JefaturaVacio('No hay incidencias pendientes.')
          : Column(
              children: <Widget>[
                for (final IncidenciaTrasladoEntity i in incidencias.take(3))
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    onTap: () => context.go(JtRutas.incidencias),
                    title: Text(i.mensaje, maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(
                      '${i.reportadoPorNombre.toUpperCase()} · ${antiguedad(i.fechaReporte)}',
                      style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
                    ),
                    trailing: AppBadgeEstado(estilo: estiloIncidenciaServicio(i)),
                  ),
              ],
            ),
    );
  }
}
