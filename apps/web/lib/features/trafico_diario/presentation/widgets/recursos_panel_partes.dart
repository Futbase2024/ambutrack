import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificacion_analisis.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recurso_turno.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/servicios_table.dart';
import 'package:material_ui/material_ui.dart';

/// Conductores en el orden del panel: primero los que están trabajando,
/// después por hora de inicio del turno
List<RecursoTurno> ordenarRecursos(List<RecursoTurno> recursos, DateTime ahora) => List<RecursoTurno>.of(recursos)
  ..sort((RecursoTurno a, RecursoTurno b) {
    final int p = a.presencia(ahora).estado.prioridad.compareTo(b.presencia(ahora).estado.prioridad);
    return p != 0 ? p : (a.inicio ?? DateTime(0)).compareTo(b.inicio ?? DateTime(0));
  });

/// Traslados (no cancelados) asignados al conductor de [r], por hora
List<TrasladoEntity> trasladosDeRecurso(RecursoTurno r, List<TrasladoEntity> traslados) => traslados
    .where(
      (TrasladoEntity t) =>
          t.idConductor == r.idConductor && GrupoPlanificacion.of(t) != GrupoPlanificacion.cancelados,
    )
    .toList()
  ..sort(
    (TrasladoEntity a, TrasladoEntity b) =>
        (a.horaProgramada ?? DateTime(0)).compareTo(b.horaProgramada ?? DateTime(0)),
  );

/// Motivo por el que no se pueden soltar [data] sobre [r] (null = se puede)
String? motivoRechazoArrastre(RecursoTurno r, TrasladosArrastrados data, Map<String, TrasladoEntity> porId) {
  final bool camilla = data.ids.any((String id) => porId[id]?.requiereCamilla ?? false);
  if (camilla && r.sinCamilla) {
    return 'El vehículo ${r.matricula} no lleva camilla';
  }
  return null;
}

/// Contador de traslados asignados al conductor
class RecursoContador extends StatelessWidget {
  const RecursoContador({required this.valor, super.key});

  final int valor;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: '$valor traslado${valor == 1 ? '' : 's'} asignado${valor == 1 ? '' : 's'} hoy',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(
          color: valor == 0 ? AppColors.gray100 : AppColors.primarySurface,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          '$valor',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: valor == 0 ? AppColors.gray500 : AppColors.primary,
          ),
        ),
      ),
    );
  }
}

/// Caja de la tarjeta (cambia de color al arrastrar encima)
class RecursoTileCaja extends StatelessWidget {
  const RecursoTileCaja({required this.ok, required this.motivo, required this.borde, required this.child, super.key});

  final bool ok;
  final String? motivo;
  final Color borde;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: ok
            ? AppColors.primarySurface
            : (motivo != null ? AppColors.error.withValues(alpha: 0.06) : Colors.white),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borde, width: ok || motivo != null ? 2 : 1),
      ),
      child: child,
    );
  }
}
