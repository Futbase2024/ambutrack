import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';

/// Tarjeta plegable de una categoría: "Nombre  OK|n incidencias" + elementos separados por líneas
class ChecklistSeccion extends StatefulWidget {
  const ChecklistSeccion({
    super.key,
    required this.titulo,
    required this.incidencias,
    required this.children,
    this.inicialmenteAbierta = false,
  });

  final String titulo;
  /// Elementos de la sección marcados como Falta o Dañado
  final int incidencias;
  final List<Widget> children;
  final bool inicialmenteAbierta;

  @override
  State<ChecklistSeccion> createState() => _ChecklistSeccionState();
}

class _ChecklistSeccionState extends State<ChecklistSeccion> {
  late bool _abierta = widget.inicialmenteAbierta;

  @override
  Widget build(BuildContext context) {
    final bool todoOk = widget.incidencias == 0;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outline),
        boxShadow: <BoxShadow>[
          BoxShadow(color: AppColors.gray900.withValues(alpha: 0.04), blurRadius: 2, offset: const Offset(0, 1)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(
            button: true,
            expanded: _abierta,
            child: InkWell(
              onTap: () => setState(() => _abierta = !_abierta),
              child: Container(
                constraints: const BoxConstraints(minHeight: 52),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: <Widget>[
                    Flexible(
                      child: Text(widget.titulo, style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface)),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      todoOk ? 'OK' : '${widget.incidencias} ${widget.incidencias == 1 ? 'incidencia' : 'incidencias'}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: todoOk ? AppColors.success : AppColors.warning,
                        fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      _abierta ? Icons.expand_less : Icons.expand_more,
                      size: 20,
                      color: AppColors.onSurfaceMuted,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_abierta)
            DecoratedBox(
              decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.outline))),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (int i = 0; i < widget.children.length; i++) ...<Widget>[
                      if (i > 0) const Divider(height: 1, thickness: 1, color: AppColors.outline),
                      widget.children[i],
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
