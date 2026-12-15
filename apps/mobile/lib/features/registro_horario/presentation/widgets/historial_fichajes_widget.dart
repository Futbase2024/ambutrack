import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_sizes.dart';
import '../../../../core/theme/app_text_styles.dart';
import 'historial/fichaje_card.dart';

/// Widget que muestra el historial de fichajes
class HistorialFichajesWidget extends StatelessWidget {
  const HistorialFichajesWidget({
    super.key,
    required this.historial,
  });

  final List<RegistroHorarioEntity> historial;

  @override
  Widget build(BuildContext context) {
    if (historial.isEmpty) {
      return const _HistorialVacio();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _TituloHistorial(total: historial.length),
        // Lista de fichajes
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: historial.length,
          itemBuilder: (BuildContext context, int index) => FichajeCard(registro: historial[index]),
        ),
      ],
    );
  }
}

/// Estado vacío compacto (se muestra dentro de una página con scroll)
class _HistorialVacio extends StatelessWidget {
  const _HistorialVacio();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.gray200.withValues(alpha: 0.3),
            blurRadius: 15,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(AppSizes.paddingLarge),
      child: Column(
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(AppSizes.paddingMedium),
            decoration: const BoxDecoration(color: AppColors.gray100, shape: BoxShape.circle),
            child: const Icon(Icons.history_rounded, size: AppSizes.iconLarge, color: AppColors.gray400),
          ),
          const SizedBox(height: 12),
          Text(
            'No hay fichajes registrados',
            style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600, color: AppColors.gray700),
          ),
          const SizedBox(height: AppSizes.spacingXSmall),
          Text(
            'Tus fichajes aparecerán aquí',
            style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w400, color: AppColors.gray500),
          ),
        ],
      ),
    );
  }
}

/// Título con contador de fichajes
class _TituloHistorial extends StatelessWidget {
  const _TituloHistorial({required this.total});

  final int total;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 12),
      child: Row(
        children: <Widget>[
          const Icon(Icons.history_rounded, size: 18, color: AppColors.gray700),
          const SizedBox(width: 6),
          Text(
            'Historial de Fichajes',
            style: AppTextStyles.subtitle.copyWith(fontWeight: FontWeight.bold, color: AppColors.gray800),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
            ),
            child: Text(
              '$total',
              style: AppTextStyles.overline.copyWith(color: AppColors.primary, letterSpacing: 0),
            ),
          ),
        ],
      ),
    );
  }
}
