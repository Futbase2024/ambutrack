import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/cobertura/cobertura_entities.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/cobertura/cobertura_estilos.dart';
import 'package:material_ui/material_ui.dart';

/// Fila de indicadores clave del periodo
class CoberturaKpis extends StatelessWidget {
  const CoberturaKpis({required this.periodo, required this.etiquetaDias, super.key});

  final CoberturaPeriodo periodo;

  /// "del mes" / "de la semana"
  final String etiquetaDias;

  @override
  Widget build(BuildContext context) {
    final CoberturaCelda total = periodo.total;
    final NivelCobertura nivel = total.nivel(diaPlanificado: total.programado > 0);
    final int libres = periodo.cargas.where((CargaPersonal c) => c.turnos == 0).length;
    return Row(
      children: <Widget>[
        Expanded(
          child: _KpiCard(
            titulo: 'Cobertura $etiquetaDias',
            valor: '${total.porcentaje}%',
            detalle: '${total.programado} de ${total.requerido} puestos',
            color: CoberturaEstilos.color(nivel),
            progreso: total.requerido == 0 ? null : (total.programado / total.requerido).clamp(0, 1).toDouble(),
          ),
        ),
        _gap,
        Expanded(
          child: _KpiCard(
            titulo: 'Huecos sin cubrir',
            valor: '${periodo.huecos}',
            detalle: periodo.huecosNoche > 0 ? '${periodo.huecosNoche} en noches' : 'puestos libres',
            color: periodo.huecos > 0 ? AppColors.error : AppColors.success,
            icono: Icons.person_off_outlined,
          ),
        ),
        _gap,
        Expanded(
          child: _KpiCard(
            titulo: 'Días críticos',
            valor: '${periodo.diasCriticos}',
            detalle: '${periodo.diasSinPlanificar} sin planificar',
            color: periodo.diasCriticos > 0 ? AppColors.warning : AppColors.success,
            icono: Icons.event_busy_outlined,
          ),
        ),
        _gap,
        Expanded(
          child: _KpiCard(
            titulo: 'Horas planificadas',
            valor: CoberturaEstilos.horas(periodo.horasPlanificadas),
            detalle: '$libres personas sin turno',
            color: AppColors.primary,
            icono: Icons.schedule,
          ),
        ),
        _gap,
        Expanded(
          child: _KpiCard(
            titulo: 'Turnos sin dotación',
            valor: '${periodo.turnosSinDotacion}',
            detalle: periodo.turnosSinDotacion > 0 ? 'no cuentan en cobertura' : 'todo asociado',
            color: periodo.turnosSinDotacion > 0 ? AppColors.warning : AppColors.gray500,
            icono: Icons.link_off,
          ),
        ),
      ],
    );
  }

  static const SizedBox _gap = SizedBox(width: AppSizes.spacingMedium);
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.titulo,
    required this.valor,
    required this.detalle,
    required this.color,
    this.icono,
    this.progreso,
  });

  final String titulo;
  final String valor;
  final String detalle;
  final Color color;
  final IconData? icono;
  final double? progreso;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSizes.paddingMedium),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
        border: Border.all(color: AppColors.gray200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              if (icono != null) ...<Widget>[
                Icon(icono, size: AppSizes.iconSmall, color: color),
                const SizedBox(width: AppSizes.spacingXs),
              ],
              Expanded(
                child: Text(
                  titulo,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: AppColors.gray500, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.spacingXs),
          Text(valor, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: color, height: 1.1)),
          const SizedBox(height: AppSizes.spacingXs),
          if (progreso != null) ...<Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progreso,
                minHeight: 5,
                color: color,
                backgroundColor: AppColors.gray100,
              ),
            ),
            const SizedBox(height: AppSizes.spacingXs),
          ],
          Text(
            detalle,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: AppColors.gray600),
          ),
        ],
      ),
    );
  }
}
