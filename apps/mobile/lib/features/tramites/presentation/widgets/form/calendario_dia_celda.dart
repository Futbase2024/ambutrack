import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';

/// Celda de un día del calendario de rango
///
/// - [extremo]: inicio o fin del rango (relleno primario).
/// - [dentroRango]: entre inicio y fin (fondo primario suave).
/// - [festivo]: número en rojo con punto debajo.
class CalendarioDiaCelda extends StatelessWidget {
  const CalendarioDiaCelda({
    super.key,
    required this.dia,
    required this.extremo,
    required this.dentroRango,
    required this.festivo,
    required this.habilitado,
    required this.onTap,
  });

  final DateTime dia;
  final bool extremo;
  final bool dentroRango;
  final bool festivo;
  final bool habilitado;
  final VoidCallback? onTap;

  Color get _colorTexto {
    if (extremo) return Colors.white;
    if (!habilitado) return AppColors.onSurfaceMuted.withValues(alpha: 0.5);
    if (festivo) return AppColors.error;
    if (dentroRango) return AppColors.primary;
    return AppColors.onSurface;
  }

  Color get _fondo {
    if (extremo) return AppColors.primary;
    if (dentroRango) return AppColors.primarySoft;
    return Colors.transparent;
  }

  @override
  Widget build(BuildContext context) {
    final bool hoy = DateUtils.isSameDay(dia, DateTime.now());
    return Semantics(
      button: onTap != null,
      selected: extremo || dentroRango,
      label: '${dia.day}${festivo ? ', festivo' : ''}',
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Material(
          color: _fondo,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 40,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Text(
                    '${dia.day}',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: _colorTexto,
                      fontWeight: extremo || hoy ? FontWeight.w700 : FontWeight.w500,
                      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                    ),
                  ),
                  if (festivo)
                    Container(
                      margin: const EdgeInsets.only(top: 2),
                      width: 4,
                      height: 4,
                      decoration: BoxDecoration(
                        color: extremo ? Colors.white : AppColors.error,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
