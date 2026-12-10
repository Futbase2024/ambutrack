import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import 'jp_formato.dart';

/// Tarjeta de una jornada sin cerrar o un inicio fuera de base pendiente
class JpFichajeCard extends StatelessWidget {
  const JpFichajeCard({super.key, required this.fichaje, this.onAprobar, this.onRechazar, this.onCerrar});

  final FichajeJefaturaEntity fichaje;
  final VoidCallback? onAprobar;
  final VoidCallback? onRechazar;
  final VoidCallback? onCerrar;

  String get _detalle {
    final FichajeJefaturaEntity f = fichaje;
    if (f.tipo == TipoFichajeJefatura.fueraBase) {
      final String distancia = f.distanciaBaseM == null ? '' : ' a ${f.distanciaBaseM} m de la base';
      return 'Inicio ${JpFormato.diaHora(f.inicioAt)}$distancia. Motivo: ${f.motivoFueraBase ?? 'sin motivo'}';
    }
    final DateTime? fin = f.finPrevisto;
    final String exceso = f.minutosExceso == null ? '' : ' (+${JpFormato.minutos(f.minutosExceso!)})';
    return 'Entrada ${JpFormato.diaHora(f.inicioAt)}'
        '${fin == null ? '' : ' · fin previsto ${JpFormato.hora(fin)}$exceso'}';
  }

  @override
  Widget build(BuildContext context) {
    final FichajeJefaturaEntity f = fichaje;
    final bool fueraBase = f.tipo == TipoFichajeJefatura.fueraBase;
    return AppTarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '${JpFormato.mayus(f.personalNombre)}${f.vehiculoMatricula != null ? ' · ${f.vehiculoMatricula}' : ''}',
                  style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface),
                ),
              ),
              AppBadgeEstado(
                estilo: fueraBase ? AppBadgeEstilo.aviso('Fuera de base') : AppBadgeEstilo.error('Sin cerrar'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(_detalle, style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted)),
          const SizedBox(height: 12),
          if (f.esPropio)
            Text(
              'Es tu fichaje: debe corregirlo otro jefe o un administrador.',
              style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted, fontStyle: FontStyle.italic),
            )
          else if (fueraBase)
            _BotonesValidar(onAprobar: onAprobar, onRechazar: onRechazar)
          else
            OutlinedButton.icon(
              onPressed: onCerrar,
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Cerrar jornada'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.warning,
                side: const BorderSide(color: AppColors.warning),
                minimumSize: const Size.fromHeight(48),
              ),
            ),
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
    return Row(
      children: <Widget>[
        Expanded(
          child: OutlinedButton(
            onPressed: onRechazar,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.error,
              side: const BorderSide(color: AppColors.error),
              minimumSize: const Size.fromHeight(48),
            ),
            child: const Text('Rechazar'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: FilledButton(
            onPressed: onAprobar,
            style: FilledButton.styleFrom(backgroundColor: AppColors.success, minimumSize: const Size.fromHeight(48)),
            child: const Text('Validar'),
          ),
        ),
      ],
    );
  }
}
