import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../utils/its_formato.dart';

/// Campo de fecha que abre el selector del sistema
class ItsCampoFecha extends StatelessWidget {
  const ItsCampoFecha({
    super.key,
    required this.etiqueta,
    required this.fecha,
    required this.onChanged,
    this.enabled = true,
    this.ayuda,
    this.textoVacio = 'Sin fecha',
  });

  final String etiqueta;
  final DateTime? fecha;
  final ValueChanged<DateTime> onChanged;
  final bool enabled;
  final String? ayuda;
  final String textoVacio;

  Future<void> _elegir(BuildContext context) async {
    final DateTime hoy = DateTime.now();
    final DateTime? elegida = await showDatePicker(
      context: context,
      initialDate: fecha ?? hoy,
      firstDate: DateTime(hoy.year - 15),
      lastDate: DateTime(hoy.year + 15),
      locale: const Locale('es'),
    );
    if (elegida != null) {
      onChanged(elegida);
    }
  }

  @override
  Widget build(BuildContext context) {
    final DateTime? f = fecha;
    return InkWell(
      onTap: enabled ? () => _elegir(context) : null,
      borderRadius: BorderRadius.circular(4),
      child: InputDecorator(
        isEmpty: false,
        decoration: InputDecoration(
          labelText: etiqueta,
          helperText: ayuda,
          enabled: enabled,
          border: const OutlineInputBorder(),
          suffixIcon: const Icon(Icons.calendar_today_outlined, size: 20),
        ),
        child: Text(
          f == null ? textoVacio : formatoFechaIts.format(f),
          style: AppTextStyles.body.copyWith(color: f == null ? AppColors.onSurfaceMuted : AppColors.onSurface),
        ),
      ),
    );
  }
}

/// Elección del resultado de la inspección
class ItsResultadoSelector extends StatelessWidget {
  const ItsResultadoSelector({super.key, required this.resultado, required this.onChanged, this.enabled = true});

  final ItsResultado resultado;
  final ValueChanged<ItsResultado> onChanged;
  final bool enabled;

  static Color _color(ItsResultado r) => switch (r) {
    ItsResultado.favorable => AppColors.success,
    ItsResultado.favorableConDeficiencias => AppColors.warning,
    ItsResultado.desfavorable => AppColors.error,
  };

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('Resultado', style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            for (final ItsResultado r in ItsResultado.values)
              ChoiceChip(
                label: Text(r.etiqueta),
                selected: r == resultado,
                selectedColor: _color(r).withValues(alpha: 0.15),
                labelStyle: AppTextStyles.bodySmall.copyWith(
                  color: r == resultado ? _color(r) : AppColors.onSurface,
                  fontWeight: r == resultado ? FontWeight.w600 : FontWeight.w400,
                ),
                onSelected: enabled ? (_) => onChanged(r) : null,
              ),
          ],
        ),
      ],
    );
  }
}

/// Botones Cancelar / Guardar (o Actualizar) del formulario
class ItsFormBotones extends StatelessWidget {
  const ItsFormBotones({super.key, required this.editando, required this.onGuardar, required this.ocupado});

  final bool editando;
  final VoidCallback? onGuardar;
  final bool ocupado;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: OutlinedButton(
            onPressed: ocupado ? null : () => Navigator.of(context).pop(),
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
            child: const Text('Cancelar'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: FilledButton.icon(
            onPressed: ocupado ? null : onGuardar,
            icon: Icon(editando ? Icons.save : Icons.add),
            label: Text(editando ? 'Actualizar' : 'Guardar'),
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary, minimumSize: const Size(0, 48)),
          ),
        ),
      ],
    );
  }
}
