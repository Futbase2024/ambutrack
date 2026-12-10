import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import 'jp_formato.dart';

/// Franja del cuadrante: cobertura y trabajadores asignados
class JpFranjaCard extends StatelessWidget {
  const JpFranjaCard({super.key, required this.franja});

  final CoberturaFranjaEntity franja;

  @override
  Widget build(BuildContext context) {
    final CoberturaFranjaEntity f = franja;
    return AppTarjeta(
      colorBorde: f.huecos > 0 ? AppColors.error : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(child: Text(f.franja.etiqueta, style: AppTextStyles.titleSmall.copyWith(color: AppColors.onSurface))),
              AppBadgeEstado(
                estilo: f.huecos > 0
                    ? AppBadgeEstilo.error('${f.huecos} sin cubrir')
                    : AppBadgeEstilo.ok('${f.cubierto}/${f.requerido} cubiertos'),
              ),
            ],
          ),
          if (f.requerido > 0) ...<Widget>[
            const SizedBox(height: 8),
            JpBarraCobertura(cubierto: f.cubierto, requerido: f.requerido),
          ],
          const SizedBox(height: 8),
          if (f.turnos.isEmpty)
            Text('Sin turnos asignados', style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted))
          else
            for (final TurnoCuadranteEntity t in f.turnos) _TurnoFila(turno: t),
        ],
      ),
    );
  }
}

/// Barra de progreso de puestos cubiertos
class JpBarraCobertura extends StatelessWidget {
  const JpBarraCobertura({super.key, required this.cubierto, required this.requerido});

  final int cubierto;
  final int requerido;

  @override
  Widget build(BuildContext context) {
    final double ratio = requerido == 0 ? 1 : (cubierto / requerido).clamp(0, 1).toDouble();
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: LinearProgressIndicator(
        value: ratio,
        minHeight: 8,
        backgroundColor: AppColors.surfaceSubtle,
        color: ratio >= 1 ? AppColors.success : (ratio >= 0.5 ? AppColors.warning : AppColors.error),
      ),
    );
  }
}

class _TurnoFila extends StatelessWidget {
  const _TurnoFila({required this.turno});

  final TurnoCuadranteEntity turno;

  @override
  Widget build(BuildContext context) {
    final TurnoCuadranteEntity t = turno;
    final String horario = <String?>[t.horaInicio, t.horaFin].whereType<String>().join('–');
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: <Widget>[
          Icon(Icons.person_outline_rounded, size: 18, color: t.ausente ? AppColors.warning : AppColors.onSurfaceMuted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${JpFormato.mayus(t.nombre)}${t.matricula != null ? ' · ${t.matricula}' : ''}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.onSurface,
                decoration: t.ausente ? TextDecoration.lineThrough : null,
              ),
            ),
          ),
          if (t.ausente)
            AppBadgeEstado(estilo: AppBadgeEstilo.aviso('Ausente'))
          else
            Text(horario, style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
        ],
      ),
    );
  }
}
