import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import 'jp_comunes.dart';
import 'jp_elementos.dart';
import 'jp_formato.dart';

const List<FontFeature> _tabulares = <FontFeature>[FontFeature.tabularFigures()];

/// Tarjeta de una jornada sin cerrar o un inicio fuera de base pendiente
class JpFichajeCard extends StatelessWidget {
  const JpFichajeCard({super.key, required this.fichaje, this.onAprobar, this.onRechazar, this.onCorregir});

  final FichajeJefaturaEntity fichaje;
  final VoidCallback? onAprobar;
  final VoidCallback? onRechazar;
  final VoidCallback? onCorregir;

  @override
  Widget build(BuildContext context) {
    final FichajeJefaturaEntity f = fichaje;
    final bool fueraBase = f.tipo == TipoFichajeJefatura.fueraBase;
    final Color color = fueraBase ? AppColors.warning : AppColors.error;
    final String dia = DateUtils.isSameDay(f.inicioAt.toLocal(), DateTime.now()) ? 'Hoy' : JpFormato.diaMes(f.inicioAt);
    return AppTarjeta(
      colorBorde: color.withValues(alpha: 0.4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '${JpFormato.mayus(f.personalNombre)}${f.esPropio ? ' (TÚ)' : ''}',
                      style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface),
                    ),
                    Text(dia, style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              JpChip.tono(fueraBase ? 'Fuera de base' : 'Incompleto', color),
            ],
          ),
          const SizedBox(height: 12),
          _Detalle(fichaje: f),
          const SizedBox(height: 12),
          if (f.esPropio)
            Text(
              'Es tu fichaje: debe corregirlo otro jefe o un administrador.',
              style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted, fontStyle: FontStyle.italic),
            )
          else if (fueraBase)
            _BotonesValidar(onAprobar: onAprobar, onRechazar: onRechazar)
          else
            FilledButton.icon(
              onPressed: onCorregir,
              icon: const Icon(Icons.edit_outlined, size: 20),
              label: const Text('Corregir'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
        ],
      ),
    );
  }
}

/// Caja gris: horas, exceso o distancia a la base, y matrícula
class _Detalle extends StatelessWidget {
  const _Detalle({required this.fichaje});

  final FichajeJefaturaEntity fichaje;

  String get _linea {
    final FichajeJefaturaEntity f = fichaje;
    final String hora = JpFormato.hora(f.inicioAt);
    if (f.tipo == TipoFichajeJefatura.fueraBase) {
      final int? m = f.distanciaBaseM;
      return 'Inicio $hora${m == null ? '' : ' · a ${m >= 1000 ? '${(m / 1000).round()} km' : '$m m'} de la base'}';
    }
    final DateTime? fin = f.finPrevisto;
    final int? exceso = f.minutosExceso;
    final String previsto = fin == null ? '' : ' · fin previsto ${JpFormato.hora(fin)}';
    return 'Entrada $hora · Sin salida$previsto${exceso == null ? '' : ' (+${JpFormato.minutos(exceso)})'}';
  }

  @override
  Widget build(BuildContext context) {
    final FichajeJefaturaEntity f = fichaje;
    final String? matricula = f.vehiculoMatricula;
    final String? motivo = f.tipo == TipoFichajeJefatura.fueraBase
        ? (f.motivoFueraBase ?? 'Sin motivo indicado')
        : null;
    return JpCajaDatos(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  _linea,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.onSurface,
                    fontWeight: FontWeight.w600,
                    fontFeatures: _tabulares,
                  ),
                ),
              ),
              if (matricula != null) ...<Widget>[
                const SizedBox(width: 8),
                Text(matricula, style: AppTextStyles.caption.copyWith(color: AppColors.onSurface)),
              ],
            ],
          ),
          if (motivo != null) ...<Widget>[
            const SizedBox(height: 4),
            Text('Motivo: $motivo', style: AppTextStyles.caption.copyWith(color: AppColors.onSurface)),
          ],
        ],
      ),
    );
  }
}

class _BotonesValidar extends StatelessWidget {
  const _BotonesValidar({required this.onAprobar, required this.onRechazar});

  final VoidCallback? onAprobar;
  final VoidCallback? onRechazar;

  @override
  Widget build(BuildContext context) {
    final RoundedRectangleBorder forma = RoundedRectangleBorder(borderRadius: BorderRadius.circular(8));
    return Row(
      children: <Widget>[
        Expanded(
          child: OutlinedButton(
            onPressed: onRechazar,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.onSurface,
              backgroundColor: AppColors.surface,
              side: const BorderSide(color: AppColors.outline),
              minimumSize: const Size.fromHeight(48),
              shape: forma,
            ),
            child: const Text('Rechazar'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: FilledButton(
            onPressed: onAprobar,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.success,
              minimumSize: const Size.fromHeight(48),
              shape: forma,
            ),
            child: const Text('Validar'),
          ),
        ),
      ],
    );
  }
}
