import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/candidato_evaluado.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/evaluador_candidatos.dart';
import 'package:material_ui/material_ui.dart';

/// Barra inferior: asignar también la pareja, atajos y botones
class AsignarConductorPie extends StatelessWidget {
  const AsignarConductorPie({
    required this.candidato,
    required this.pareja,
    required this.incluirPareja,
    required this.onIncluirPareja,
    required this.onCancelar,
    required this.onAsignar,
    super.key,
  });

  final CandidatoEvaluado? candidato;
  final TrasladoEntity? pareja;
  final bool incluirPareja;
  final ValueChanged<bool> onIncluirPareja;
  final VoidCallback onCancelar;
  final VoidCallback onAsignar;

  @override
  Widget build(BuildContext context) {
    final TrasladoEntity? p = pareja;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: const BoxDecoration(
        color: AppColors.gray50,
        border: Border(top: BorderSide(color: AppColors.tableBorder)),
      ),
      child: Row(
        children: <Widget>[
          if (p != null) ...<Widget>[
            SizedBox(
              width: 18,
              height: 18,
              child: Checkbox(
                value: incluirPareja,
                onChanged: (bool? v) => onIncluirPareja(v ?? false),
                activeColor: AppColors.primary,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'Incluir la ${(p.tipoTraslado ?? '').toLowerCase()} de las '
              '${EvaluadorCandidatos.hhmm(p.horaProgramada?.toLocal())}',
              style: const TextStyle(fontSize: 12.5, color: AppColors.gray800),
            ),
            const SizedBox(width: 16),
          ],
          const Expanded(
            child: Text(
              '↑↓ seleccionar · Intro asignar · Doble clic asignar · Esc cerrar',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.5, color: AppColors.gray500),
            ),
          ),
          OutlinedButton(
            onPressed: onCancelar,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.gray700,
              side: const BorderSide(color: AppColors.gray300),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            ),
            child: const Text('Cancelar'),
          ),
          const SizedBox(width: 10),
          _BotonAsignar(candidato: candidato, onAsignar: onAsignar),
        ],
      ),
    );
  }
}

class _BotonAsignar extends StatelessWidget {
  const _BotonAsignar({required this.candidato, required this.onAsignar});

  final CandidatoEvaluado? candidato;
  final VoidCallback onAsignar;

  @override
  Widget build(BuildContext context) {
    final CandidatoEvaluado? c = candidato;
    final bool conAvisos = c != null && c.avisos.isNotEmpty;
    final Widget boton = FilledButton.icon(
      onPressed: c != null && c.seleccionable ? onAsignar : null,
      icon: Icon(conAvisos ? Icons.warning_amber_rounded : Icons.check, size: 18),
      label: Text(conAvisos ? 'Asignar igualmente' : 'Asignar'),
      style: FilledButton.styleFrom(
        backgroundColor: conAvisos ? AppColors.warning : AppColors.primary,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
    );
    return conAvisos ? Tooltip(message: c.avisos.join('\n'), child: boton) : boton;
  }
}
