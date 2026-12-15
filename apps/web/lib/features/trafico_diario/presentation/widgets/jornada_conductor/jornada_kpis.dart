import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/jornada_conductor_resumen.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/jornada_conductor/jornada_format.dart';
import 'package:material_ui/material_ui.dart';

/// Fila de indicadores de la jornada
class JornadaKpis extends StatelessWidget {
  const JornadaKpis({required this.resumen, super.key});

  final JornadaConductorResumen resumen;

  @override
  Widget build(BuildContext context) {
    final int? ocupacion = resumen.ocupacion;
    // Misma altura para todas (la de ocupación lleva barra de progreso)
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _Kpi(valor: '${resumen.traslados.length}', etiqueta: 'Asignados', color: AppColors.primary),
          _Kpi(valor: '${resumen.realizados}', etiqueta: 'Realizados', color: AppColors.success),
          _Kpi(valor: '${resumen.enCurso}', etiqueta: 'En curso', color: AppColors.secondary),
          _Kpi(valor: '${resumen.pendientes}', etiqueta: 'Pendientes', color: AppColors.warning),
          _Kpi(valor: JornadaFormat.duracion(resumen.libre), etiqueta: 'Libre en turno', color: AppColors.info),
          _Kpi(
            valor: ocupacion == null ? '—' : '$ocupacion%',
            etiqueta: 'Ocupación',
            color: ocupacion != null && ocupacion > 90 ? AppColors.error : AppColors.primary,
            progreso: ocupacion == null ? null : ocupacion / 100,
          ),
        ],
      ),
    );
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi({required this.valor, required this.etiqueta, required this.color, this.progreso});

  final String valor;
  final String etiqueta;
  final Color color;
  final double? progreso;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.18)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Text(valor, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: color)),
            const SizedBox(height: 2),
            Text(etiqueta, style: const TextStyle(fontSize: 11.5, color: AppColors.gray600)),
            if (progreso != null) ...<Widget>[
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progreso,
                  minHeight: 4,
                  color: color,
                  backgroundColor: AppColors.gray200,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
