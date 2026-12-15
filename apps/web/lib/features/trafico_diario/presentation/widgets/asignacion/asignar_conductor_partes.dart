import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form_style.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/candidato_evaluado.dart';
import 'package:material_ui/material_ui.dart';

/// Barra de título del diálogo de asignación
class AsignarConductorTitulo extends StatelessWidget {
  const AsignarConductorTitulo({required this.total, required this.onCerrar, super.key});

  final int total;
  final VoidCallback onCerrar;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 10, 12),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.tableBorder))),
      child: Row(
        children: <Widget>[
          const Icon(Icons.assignment_ind_outlined, size: 20, color: AppColors.primary),
          const SizedBox(width: 10),
          const Text(
            'Asignación de conductor',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.gray900),
          ),
          const SizedBox(width: 12),
          Text(
            total == 1 ? '1 traslado' : '$total traslados',
            style: const TextStyle(fontSize: 12.5, color: AppColors.gray500),
          ),
          const Spacer(),
          IconButton(
            tooltip: 'Cerrar (Esc)',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.close, size: 20, color: AppColors.gray500),
            onPressed: onCerrar,
          ),
        ],
      ),
    );
  }
}

/// Búsqueda, resumen de candidatos y mostrar/ocultar no aptos
class AsignarConductorHerramientas extends StatelessWidget {
  const AsignarConductorHerramientas({
    required this.busqueda,
    required this.candidatos,
    required this.noAptos,
    required this.verNoAptos,
    required this.onVerNoAptos,
    super.key,
  });

  final TextEditingController busqueda;
  final List<CandidatoEvaluado> candidatos;
  final int noAptos;
  final bool verNoAptos;
  final ValueChanged<bool> onVerNoAptos;

  int _contar(NivelCandidato n) => candidatos.where((CandidatoEvaluado c) => c.nivel == n).length;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        SizedBox(
          width: 300,
          height: GestionFormStyle.fieldHeight,
          child: TextField(
            controller: busqueda,
            autofocus: true,
            style: GestionFormStyle.text,
            decoration: GestionFormStyle.decoration(
              hint: 'Buscar conductor o matrícula…',
              suffix: const Icon(Icons.search, size: 18, color: AppColors.gray400),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            '${candidatos.length} conductores de turno · '
            '${_contar(NivelCandidato.recomendado)} recomendados · '
            '${_contar(NivelCandidato.conAvisos)} con avisos',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12.5, color: AppColors.gray600),
          ),
        ),
        if (noAptos > 0) ...<Widget>[
          SizedBox(
            width: 18,
            height: 18,
            child: Checkbox(
              value: verNoAptos,
              onChanged: (bool? v) => onVerNoAptos(v ?? false),
              activeColor: AppColors.primary,
            ),
          ),
          const SizedBox(width: 8),
          Text('Mostrar no aptos ($noAptos)', style: const TextStyle(fontSize: 12.5, color: AppColors.gray700)),
        ],
      ],
    );
  }
}

/// Aviso general sobre la selección (p. ej. traslados que se solapan)
class AsignarConductorAviso extends StatelessWidget {
  const AsignarConductorAviso({required this.texto, super.key});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.warning_amber_rounded, size: 16, color: AppColors.warning),
          const SizedBox(width: 8),
          Expanded(child: Text(texto, style: const TextStyle(fontSize: 12.5, color: AppColors.gray800))),
        ],
      ),
    );
  }
}
