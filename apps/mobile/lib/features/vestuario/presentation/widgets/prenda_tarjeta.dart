import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import 'vestuario_comunes.dart';

/// Tarjeta de prenda de la cuadrícula (icono + badge arriba, nombre y talla abajo)
///
/// [ancha]: ocupa las dos columnas, con el badge a la derecha.
class PrendaTarjeta extends StatelessWidget {
  const PrendaTarjeta({super.key, required this.prenda, this.ancha = false, this.enCurso = false, this.onTap});

  final VestuarioEntity prenda;
  final bool ancha;

  /// Tiene una solicitud abierta
  final bool enCurso;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final AppBadgeEstilo estilo = estiloEstadoPrenda(prenda);
    final Widget icono = _IconoPrenda(prenda: prenda, estilo: estilo);
    final Widget badge = AppBadgeEstado(estilo: estilo);
    final Widget textos = _Textos(prenda: prenda, enCurso: enCurso);
    return AppTarjeta(
      onTap: onTap,
      child: ancha
          ? Row(
              children: <Widget>[
                icono,
                const SizedBox(width: 12),
                Expanded(child: textos),
                const SizedBox(width: 8),
                badge,
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[icono, Flexible(child: badge)],
                ),
                const Spacer(),
                const SizedBox(height: 12),
                textos,
              ],
            ),
    );
  }
}

/// Cuadro de 40 px con el icono de la prenda (ámbar si está desgastada)
class _IconoPrenda extends StatelessWidget {
  const _IconoPrenda({required this.prenda, required this.estilo});

  final VestuarioEntity prenda;
  final AppBadgeEstilo estilo;

  @override
  Widget build(BuildContext context) {
    final Color color = estilo.punto ?? AppColors.onSurfaceMuted;
    final bool normal = color == AppColors.secondary;
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: normal ? AppColors.primarySoft : color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(iconoPrenda(prenda.prenda), size: 22, color: normal ? AppColors.primary : color),
    );
  }
}

class _Textos extends StatelessWidget {
  const _Textos({required this.prenda, required this.enCurso});

  final VestuarioEntity prenda;
  final bool enCurso;

  static final DateFormat _fecha = DateFormat('dd/MM/yyyy');

  @override
  Widget build(BuildContext context) {
    final DateTime fecha = prenda.activo ? prenda.fechaEntrega : (prenda.fechaDevolucion ?? prenda.fechaEntrega);
    final String detalle = <String>[
      'Talla ${prenda.talla}',
      if ((prenda.cantidad ?? 1) > 1) 'x${prenda.cantidad}',
      _fecha.format(fecha),
    ].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          capitalizar(prenda.prenda),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.body.copyWith(color: AppColors.onSurface, fontWeight: FontWeight.w600, height: 1.25),
        ),
        const SizedBox(height: 2),
        Text(
          detalle,
          style: AppTextStyles.caption.copyWith(
            color: AppColors.onSurfaceMuted,
            fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
          ),
        ),
        if (enCurso) ...<Widget>[
          const SizedBox(height: 4),
          Text(
            'Solicitud en curso',
            style: AppTextStyles.caption.copyWith(color: AppColors.warning, fontWeight: FontWeight.w600),
          ),
        ],
      ],
    );
  }
}
