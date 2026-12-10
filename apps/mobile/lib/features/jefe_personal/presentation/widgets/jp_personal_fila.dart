import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../core/widgets/tarjetas/app_tarjeta.dart';
import 'jp_formato.dart';

/// Fila de la plantilla: avatar con iniciales, nombre, categoría y estado de hoy
class JpPersonalFila extends StatelessWidget {
  const JpPersonalFila({super.key, required this.personal, required this.onTap});

  final PersonalEstadoEntity personal;
  final VoidCallback onTap;

  String get _iniciales {
    final List<String> partes = personal.nombreCompleto.split(' ').where((String p) => p.isNotEmpty).toList();
    return partes.take(2).map((String p) => p[0]).join().toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final PersonalEstadoEntity p = personal;
    final String? detalle = p.detalle;
    return AppTarjeta(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: <Widget>[
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.primarySoft,
            child: Text(_iniciales, style: AppTextStyles.caption.copyWith(color: AppColors.primary)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  JpFormato.mayus(p.nombreCompleto),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface),
                ),
                Text(
                  <String?>[p.categoria, detalle].whereType<String>().join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          AppBadgeEstado(estilo: JpFormato.badgePersonal(p.estado)),
        ],
      ),
    );
  }
}
