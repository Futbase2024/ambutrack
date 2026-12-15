import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificacion_analisis.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificar_acciones.dart';
import 'package:material_ui/material_ui.dart';

/// Botones rápidos de una fila (aparecen al pasar el ratón)
class PlanificarRowActions extends StatelessWidget {
  const PlanificarRowActions({
    required this.traslado,
    required this.acciones,
    required this.analisis,
    required this.onDetalle,
    super.key,
  });

  final TrasladoEntity traslado;
  final PlanificarAcciones acciones;
  final PlanificacionAnalisis analisis;
  final VoidCallback onDetalle;

  @override
  Widget build(BuildContext context) {
    final TrasladoEntity t = traslado;
    final GrupoPlanificacion grupo = GrupoPlanificacion.of(t);
    final bool cerrado = grupo == GrupoPlanificacion.finalizados || grupo == GrupoPlanificacion.cancelados;
    final TrasladoEntity? pareja = analisis.pareja[t.id];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (!cerrado && t.idConductor == null)
          _Accion(
            icon: Icons.person_add_alt_1_outlined,
            tooltip: 'Asignar conductor (A)',
            color: AppColors.primary,
            onTap: () => acciones.asignarConDialogo(acciones.idsDe(t)),
          ),
        if (!cerrado && pareja != null && pareja.idConductor == null && t.idConductor == null)
          _Accion(
            icon: Icons.link,
            tooltip: 'Asignar ida y vuelta juntas',
            color: AppColors.primary,
            onTap: () => acciones.asignarConDialogo(<String>[t.id, pareja.id]),
          ),
        if (!cerrado && t.idConductor != null)
          _Accion(
            icon: Icons.person_remove_outlined,
            tooltip: 'Desasignar conductor (D)',
            color: AppColors.warning,
            onTap: () => acciones.desasignar(acciones.idsDe(t)),
          ),
        if (!cerrado && t.horaProgramada != null)
          _Accion(
            icon: Icons.schedule,
            tooltip: 'Modificar hora (H)',
            color: AppColors.secondaryLight,
            onTap: () => acciones.modificarHora(t),
          ),
        if (PlanificarAcciones.esReactivable(t))
          _Accion(
            icon: Icons.restore,
            tooltip: 'Reactivar traslado (R)',
            color: AppColors.success,
            onTap: () => acciones.reactivar(t),
          ),
        _Accion(
          icon: Icons.visibility_outlined,
          tooltip: 'Ver detalles (Intro)',
          color: AppColors.info,
          onTap: onDetalle,
        ),
      ],
    );
  }
}

class _Accion extends StatelessWidget {
  const _Accion({required this.icon, required this.tooltip, required this.color, required this.onTap});

  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: Padding(
          // Cabe en las filas más bajas (26 px)
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
          child: Icon(icon, size: 16, color: color),
        ),
      ),
    );
  }
}

/// Aviso de la última asignación con botón "Deshacer"
class PlanificarDeshacerBanner extends StatelessWidget {
  const PlanificarDeshacerBanner({required this.accion, required this.onCerrar, super.key});

  final AccionDeshacer accion;
  final VoidCallback onCerrar;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: const BoxDecoration(
        color: AppColors.gray800,
        border: Border(top: BorderSide(color: AppColors.gray700)),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.check_circle_outline, size: 16, color: AppColors.success),
          const SizedBox(width: 8),
          Expanded(
            child: Text(accion.descripcion, style: const TextStyle(fontSize: 13, color: Colors.white)),
          ),
          TextButton.icon(
            onPressed: accion.deshacer,
            icon: const Icon(Icons.undo, size: 16),
            label: const Text('Deshacer (Ctrl+Z)'),
            style: TextButton.styleFrom(foregroundColor: AppColors.primaryLight),
          ),
          IconButton(
            tooltip: 'Cerrar',
            onPressed: onCerrar,
            icon: const Icon(Icons.close, size: 16, color: AppColors.gray300),
          ),
        ],
      ),
    );
  }
}
