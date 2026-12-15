import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/widgets/form/its_form_data.dart';
import 'package:material_ui/material_ui.dart';

/// Editor de las deficiencias detectadas en la ITS (descripción, gravedad y subsanación)
class ItsDeficienciasEditor extends StatelessWidget {
  const ItsDeficienciasEditor({required this.deficiencias, required this.onChanged, super.key});

  /// Lista mutable del formulario
  final List<ItsDeficienciaEdit> deficiencias;
  final VoidCallback onChanged;

  void _anadir() {
    deficiencias.add(ItsDeficienciaEdit());
    onChanged();
  }

  void _quitar(ItsDeficienciaEdit d) {
    deficiencias.remove(d);
    d.dispose();
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (deficiencias.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: Text('Sin deficiencias anotadas', style: TextStyle(fontSize: 12.5, color: AppColors.gray500)),
          ),
        for (final ItsDeficienciaEdit d in deficiencias)
          _DeficienciaFila(
            key: ObjectKey(d),
            deficiencia: d,
            onChanged: onChanged,
            onQuitar: () => _quitar(d),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _anadir,
            icon: const Icon(Icons.add, size: 16),
            label: const Text('Añadir deficiencia'),
            style: TextButton.styleFrom(foregroundColor: AppColors.primary),
          ),
        ),
      ],
    );
  }
}

class _DeficienciaFila extends StatelessWidget {
  const _DeficienciaFila({
    required this.deficiencia,
    required this.onChanged,
    required this.onQuitar,
    super.key,
  });

  final ItsDeficienciaEdit deficiencia;
  final VoidCallback onChanged;
  final VoidCallback onQuitar;

  @override
  Widget build(BuildContext context) {
    final ItsDeficienciaEdit d = deficiencia;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: <Widget>[
          Expanded(
            child: GestionTextField(
              controller: d.descripcion,
              hint: 'Descripción de la deficiencia',
              validator: GestionFormStyle.requerido,
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 110,
            child: GestionDropdownField<ItsGravedad>(
              value: d.gravedad,
              options: ItsFormOptions.gravedades,
              onChanged: (ItsGravedad? v) {
                d.gravedad = v ?? ItsGravedad.leve;
                onChanged();
              },
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 120,
            child: GestionCheckField(
              value: d.subsanada,
              text: 'Subsanada',
              onChanged: (bool v) {
                d.subsanada = v;
                onChanged();
              },
            ),
          ),
          IconButton(
            tooltip: 'Quitar deficiencia',
            onPressed: onQuitar,
            icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.error),
          ),
        ],
      ),
    );
  }
}
