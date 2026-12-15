import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/jefatura/jefatura_motivo_dialog.dart';

/// Lista editable de deficiencias de la inspección (descripción, gravedad, subsanada)
class ItsDeficienciasEditor extends StatelessWidget {
  const ItsDeficienciasEditor({super.key, required this.deficiencias, required this.onChanged, this.enabled = true});

  final List<ItsDeficiencia> deficiencias;
  final ValueChanged<List<ItsDeficiencia>> onChanged;
  final bool enabled;

  Future<void> _anadir(BuildContext context) async {
    final String? texto = await pedirMotivoJefatura(
      context,
      titulo: 'Nueva deficiencia',
      mensaje: 'Describe la deficiencia anotada en el certificado.',
      confirmar: 'Añadir',
      color: AppColors.warning,
      icono: Icons.build_outlined,
    );
    if (texto != null && texto.trim().isNotEmpty) {
      onChanged(<ItsDeficiencia>[...deficiencias, ItsDeficiencia(descripcion: texto.trim())]);
    }
  }

  void _cambiar(int i, ItsDeficiencia d) => onChanged(List<ItsDeficiencia>.of(deficiencias)..[i] = d);

  void _quitar(int i) => onChanged(List<ItsDeficiencia>.of(deficiencias)..removeAt(i));

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text('Deficiencias', style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
            ),
            TextButton.icon(
              onPressed: enabled ? () => _anadir(context) : null,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Añadir'),
            ),
          ],
        ),
        if (deficiencias.isEmpty)
          Text('Sin deficiencias', style: AppTextStyles.bodySmall.copyWith(color: AppColors.onSurfaceMuted)),
        for (int i = 0; i < deficiencias.length; i++)
          _FilaDeficiencia(
            deficiencia: deficiencias[i],
            enabled: enabled,
            onChanged: (ItsDeficiencia d) => _cambiar(i, d),
            onQuitar: () => _quitar(i),
          ),
      ],
    );
  }
}

class _FilaDeficiencia extends StatelessWidget {
  const _FilaDeficiencia({
    required this.deficiencia,
    required this.enabled,
    required this.onChanged,
    required this.onQuitar,
  });

  final ItsDeficiencia deficiencia;
  final bool enabled;
  final ValueChanged<ItsDeficiencia> onChanged;
  final VoidCallback onQuitar;

  void _subsanar(bool? v) {
    final bool subsanada = v ?? false;
    onChanged(
      ItsDeficiencia(
        descripcion: deficiencia.descripcion,
        gravedad: deficiencia.gravedad,
        subsanada: subsanada,
        fechaSubsanacion: subsanada ? (deficiencia.fechaSubsanacion ?? DateTime.now()) : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ItsDeficiencia d = deficiencia;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
      decoration: BoxDecoration(color: AppColors.surfaceSubtle, borderRadius: BorderRadius.circular(10)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(child: Text(d.descripcion, style: AppTextStyles.bodySmall)),
              IconButton(
                onPressed: enabled ? onQuitar : null,
                tooltip: 'Quitar',
                icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.onSurfaceMuted),
              ),
            ],
          ),
          _Chips(deficiencia: d, enabled: enabled, onChanged: onChanged, onSubsanar: _subsanar),
        ],
      ),
    );
  }
}

/// Gravedad (leve/grave) y subsanada
class _Chips extends StatelessWidget {
  const _Chips({required this.deficiencia, required this.enabled, required this.onChanged, required this.onSubsanar});

  final ItsDeficiencia deficiencia;
  final bool enabled;
  final ValueChanged<ItsDeficiencia> onChanged;
  final ValueChanged<bool?> onSubsanar;

  @override
  Widget build(BuildContext context) {
    final ItsDeficiencia d = deficiencia;
    final bool grave = d.gravedad == ItsGravedad.grave;
    return Wrap(
      spacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        FilterChip(
          label: Text(grave ? 'Grave' : 'Leve'),
          selected: grave,
          selectedColor: AppColors.error.withValues(alpha: 0.15),
          onSelected: enabled
              ? (bool v) => onChanged(d.copyWith(gravedad: v ? ItsGravedad.grave : ItsGravedad.leve))
              : null,
        ),
        FilterChip(
          label: const Text('Subsanada'),
          selected: d.subsanada,
          selectedColor: AppColors.success.withValues(alpha: 0.15),
          onSelected: enabled ? onSubsanar : null,
        ),
      ],
    );
  }
}
