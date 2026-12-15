import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import 'jp_formato.dart';

/// Tira horizontal de días (2 antes y 4 después del elegido) + botón de calendario
class JpTiraDias extends StatelessWidget {
  const JpTiraDias({super.key, required this.seleccionado, required this.onElegir});

  final DateTime seleccionado;
  final ValueChanged<DateTime> onElegir;

  Future<void> _abrirCalendario(BuildContext context) async {
    final DateTime? f = await showDatePicker(
      context: context,
      initialDate: seleccionado,
      firstDate: DateTime(seleccionado.year - 1),
      lastDate: DateTime(seleccionado.year + 1, 12, 31),
    );
    if (f != null) {
      onElegir(DateTime(f.year, f.month, f.day));
    }
  }

  @override
  Widget build(BuildContext context) {
    final DateTime s = seleccionado;
    // Por calendario (no por horas): evita saltos con el cambio de hora
    final List<DateTime> dias = <DateTime>[for (int i = -2; i <= 4; i++) DateTime(s.year, s.month, s.day + i)];
    return SizedBox(
      height: 56,
      child: Row(
        children: <Widget>[
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: dias.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (BuildContext context, int i) =>
                  _DiaBoton(dia: dias[i], activo: DateUtils.isSameDay(dias[i], s), onTap: () => onElegir(dias[i])),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            tooltip: 'Elegir fecha',
            onPressed: () => _abrirCalendario(context),
            icon: const Icon(Icons.calendar_month_outlined, color: AppColors.primary),
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          ),
        ],
      ),
    );
  }
}

class _DiaBoton extends StatelessWidget {
  const _DiaBoton({required this.dia, required this.activo, required this.onTap});

  final DateTime dia;
  final bool activo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool hoy = DateUtils.isSameDay(dia, DateTime.now());
    final Color texto = activo ? Colors.white : AppColors.onSurface;
    return Semantics(
      selected: activo,
      button: true,
      child: Material(
        color: activo ? AppColors.primary : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: activo ? BorderSide.none : const BorderSide(color: AppColors.outline),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            width: 56,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Text(
                  hoy ? 'Hoy' : JpFormato.diaSemana(dia),
                  style: AppTextStyles.caption.copyWith(color: activo ? Colors.white : AppColors.onSurfaceMuted),
                ),
                Text(
                  '${dia.day}',
                  style: AppTextStyles.subtitle.copyWith(
                    color: texto,
                    fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
