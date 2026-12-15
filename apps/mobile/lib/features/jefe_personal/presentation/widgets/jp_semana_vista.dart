import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import 'jp_formato.dart';

const List<FontFeature> _tabulares = <FontFeature>[FontFeature.tabularFigures()];

/// Vista semanal del cuadrante: una tarjeta por día con la cobertura de cada franja
class JpSemanaLista extends StatelessWidget {
  const JpSemanaLista({super.key, required this.dias, required this.onAbrirDia, required this.onRefrescar});

  final List<CoberturaDiaEntity> dias;
  final ValueChanged<DateTime> onAbrirDia;
  final Future<void> Function() onRefrescar;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefrescar,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        itemCount: dias.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (BuildContext context, int i) => _DiaTarjeta(dia: dias[i], onTap: () => onAbrirDia(dias[i].fecha)),
      ),
    );
  }
}

class _DiaTarjeta extends StatelessWidget {
  const _DiaTarjeta({required this.dia, required this.onTap});

  final CoberturaDiaEntity dia;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final CoberturaDiaEntity d = dia;
    final bool hoy = DateUtils.isSameDay(d.fecha, DateTime.now());
    final int huecos = d.huecos;
    return AppTarjeta(
      onTap: onTap,
      colorBorde: huecos > 0 ? AppColors.error.withValues(alpha: 0.4) : (hoy ? AppColors.primary : null),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '${hoy ? 'Hoy · ' : ''}${JpFormato.diaLargo(d.fecha)}',
                  style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface),
                ),
              ),
              Text(
                huecos == 0 ? 'Completo' : (huecos == 1 ? '1 hueco' : '$huecos huecos'),
                style: AppTextStyles.caption.copyWith(
                  color: huecos == 0 ? AppColors.success : AppColors.emergency,
                  fontWeight: FontWeight.w600,
                  fontFeatures: _tabulares,
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.onSurfaceMuted),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              for (int i = 0; i < d.franjas.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(width: 8),
                Expanded(child: _FranjaMini(franja: d.franjas[i])),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// "Mañana 12/12" con fondo verde (completa), rojo (huecos) o gris (sin dotación)
class _FranjaMini extends StatelessWidget {
  const _FranjaMini({required this.franja});

  final CoberturaFranjaEntity franja;

  @override
  Widget build(BuildContext context) {
    final CoberturaFranjaEntity f = franja;
    final Color color = f.requerido == 0
        ? AppColors.onSurfaceMuted
        : (f.huecos > 0 ? AppColors.emergency : AppColors.success);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: f.requerido == 0 ? AppColors.surfaceSubtle : color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: <Widget>[
          Text(f.franja.etiqueta, style: AppTextStyles.caption.copyWith(color: AppColors.onSurface)),
          Text(
            f.requerido == 0 ? '${f.cubierto}' : '${f.cubierto}/${f.requerido}',
            style: AppTextStyles.subtitle.copyWith(color: color, fontFeatures: _tabulares),
          ),
        ],
      ),
    );
  }
}
