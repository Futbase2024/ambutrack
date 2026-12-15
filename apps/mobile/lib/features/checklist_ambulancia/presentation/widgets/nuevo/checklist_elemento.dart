import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';

/// Elemento del checklist: nombre + OK / Falta / Dañado / N/A
///
/// Con "Falta" o "Dañado" aparece la observación (obligatoria al enviar).
class ChecklistElemento extends StatefulWidget {
  const ChecklistElemento({
    super.key,
    required this.item,
    required this.resultado,
    required this.observacion,
    required this.onCambio,
  });

  final ItemChecklistEntity item;
  final ResultadoItem? resultado;
  final String? observacion;

  /// Nuevo resultado y su observación (null si no es incidencia)
  final void Function(ResultadoItem resultado, String? observacion) onCambio;

  @override
  State<ChecklistElemento> createState() => _ChecklistElementoState();
}

class _ChecklistElementoState extends State<ChecklistElemento> {
  late final TextEditingController _obs = TextEditingController(text: widget.observacion);

  @override
  void dispose() {
    _obs.dispose();
    super.dispose();
  }

  void _elegir(ResultadoItem r) => widget.onCambio(r, r.esIncidencia ? _obs.text : null);

  @override
  Widget build(BuildContext context) {
    final ResultadoItem? actual = widget.resultado;
    final int? cantidad = widget.item.cantidadRequerida;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text.rich(
            TextSpan(
              text: widget.item.itemNombre,
              children: <InlineSpan>[
                if (cantidad != null)
                  TextSpan(text: '  ×$cantidad', style: const TextStyle(color: AppColors.onSurfaceMuted)),
              ],
            ),
            style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w400, color: AppColors.onSurface),
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              for (final ResultadoItem r in _orden) ...<Widget>[
                if (r != _orden.first) const SizedBox(width: 8),
                Expanded(
                  flex: r == ResultadoItem.noAplica ? 2 : 3,
                  child: _BotonResultado(resultado: r, activo: actual == r, onTap: () => _elegir(r)),
                ),
              ],
            ],
          ),
          if (actual?.esIncidencia ?? false) ...<Widget>[
            const SizedBox(height: 8),
            _CampoObservacion(
              controller: _obs,
              onChanged: (String texto) => widget.onCambio(actual!, texto),
            ),
          ],
        ],
      ),
    );
  }

  static const List<ResultadoItem> _orden = <ResultadoItem>[
    ResultadoItem.presente,
    ResultadoItem.ausente,
    ResultadoItem.danado,
    ResultadoItem.noAplica,
  ];
}

class _BotonResultado extends StatelessWidget {
  const _BotonResultado({required this.resultado, required this.activo, required this.onTap});

  final ResultadoItem resultado;
  final bool activo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (String etiqueta, Color fondo, Color borde, Color texto) = switch (resultado) {
      ResultadoItem.presente => ('OK', AppColors.success, AppColors.success, Colors.white),
      ResultadoItem.ausente => ('Falta', AppColors.warning.withValues(alpha: 0.2), AppColors.warning, AppColors.onSurface),
      ResultadoItem.danado => ('Dañado', AppColors.emergency, AppColors.emergency, Colors.white),
      ResultadoItem.noAplica => ('N/A', AppColors.onSurfaceMuted, AppColors.onSurfaceMuted, Colors.white),
    };
    final BorderRadius radio = BorderRadius.circular(10);
    return Semantics(
      button: true,
      selected: activo,
      label: resultado == ResultadoItem.noAplica ? 'No aplica' : etiqueta,
      excludeSemantics: true,
      child: Material(
        color: activo ? fondo : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radio,
          side: BorderSide(
            color: activo ? borde : AppColors.outline,
            width: activo && resultado == ResultadoItem.ausente ? 2 : 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radio,
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            alignment: Alignment.center,
            child: Text(
              etiqueta,
              maxLines: 1,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: activo ? texto : AppColors.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CampoObservacion extends StatelessWidget {
  const _CampoObservacion({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder borde(Color color, {double width = 1}) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: color, width: width),
        );
    return TextField(
      controller: controller,
      onChanged: onChanged,
      minLines: 1,
      maxLines: 3,
      textCapitalization: TextCapitalization.sentences,
      textInputAction: TextInputAction.done,
      style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w400, color: AppColors.onSurface),
      decoration: InputDecoration(
        isDense: true,
        hintText: 'Describe qué falta o qué ocurre...',
        hintStyle: const TextStyle(color: AppColors.onSurfaceMuted),
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: borde(AppColors.outline),
        enabledBorder: borde(AppColors.outline),
        focusedBorder: borde(AppColors.primary, width: 2),
      ),
    );
  }
}
