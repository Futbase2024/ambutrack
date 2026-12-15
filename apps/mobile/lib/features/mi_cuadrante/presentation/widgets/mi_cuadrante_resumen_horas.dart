import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../cubit/mi_cuadrante_agenda.dart';
import '../cubit/mi_cuadrante_jornada.dart';

/// Horas del periodo visible: planificadas, fichadas y diferencia
class MiCuadranteResumenHoras extends StatelessWidget {
  const MiCuadranteResumenHoras({super.key, required this.resumen, required this.titulo});

  final ResumenHoras resumen;

  /// "Esta semana", "Diciembre"...
  final String titulo;

  @override
  Widget build(BuildContext context) {
    return AppTarjeta(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(titulo.toUpperCase(), style: AppTextStyles.overline.copyWith(color: AppColors.onSurfaceMuted)),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: _Dato(
                  etiqueta: 'Planificadas',
                  valor: formatoDuracion(resumen.planificadas),
                  detalle: '${resumen.turnos} ${resumen.turnos == 1 ? 'turno' : 'turnos'}',
                ),
              ),
              Expanded(
                child: _Dato(
                  etiqueta: 'Fichadas',
                  valor: formatoDuracion(resumen.reales),
                  detalle: '${resumen.turnosCerrados} cerrados',
                ),
              ),
              Expanded(child: _Diferencia(resumen: resumen)),
            ],
          ),
        ],
      ),
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato({required this.etiqueta, required this.valor, required this.detalle, this.color});

  final String etiqueta;
  final String valor;
  final String detalle;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(etiqueta, style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
        const SizedBox(height: 2),
        Text(
          valor,
          style: AppTextStyles.titleSmall.copyWith(
            color: color ?? AppColors.onSurface,
            fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
          ),
        ),
        Text(detalle, style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
      ],
    );
  }
}

/// Diferencia fichadas − planificadas de los turnos cerrados ("+1 h 20 min")
class _Diferencia extends StatelessWidget {
  const _Diferencia({required this.resumen});

  final ResumenHoras resumen;

  @override
  Widget build(BuildContext context) {
    if (resumen.turnosCerrados == 0) {
      return const _Dato(etiqueta: 'Diferencia', valor: '—', detalle: 'sin turnos cerrados');
    }
    final Duration d = resumen.diferencia;
    final bool igual = d.inMinutes.abs() < 1;
    final String signo = d.isNegative ? '−' : '+';
    return _Dato(
      etiqueta: 'Diferencia',
      valor: igual ? '0 min' : '$signo${formatoDuracion(d.abs())}',
      detalle: 'en turnos cerrados',
      color: igual ? AppColors.success : (d.isNegative ? AppColors.warning : AppColors.info),
    );
  }
}
