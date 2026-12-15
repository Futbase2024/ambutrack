import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificacion_analisis.dart';
import 'package:material_ui/material_ui.dart';

/// Filtros rápidos de los indicadores de la planificación
enum FiltroRapidoPlanificacion {
  sinAsignar('Sin asignar', Icons.person_off_outlined, AppColors.warning),
  asignados('Asignados', Icons.assignment_ind_outlined, AppColors.info),
  enCurso('En curso', Icons.local_shipping_outlined, AppColors.primary),
  finalizados('Finalizados', Icons.check_circle_outline, AppColors.success),
  cancelados('Cancelados', Icons.cancel_outlined, AppColors.gray500),
  urgentes('Urgentes', Icons.schedule, AppColors.error),
  conflictos('Conflictos', Icons.warning_amber_rounded, AppColors.warning);

  const FiltroRapidoPlanificacion(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;

  String get tooltip => switch (this) {
    urgentes => 'Sin conductor y faltan menos de 2 horas',
    conflictos => 'Solapes del mismo conductor, fuera de turno o vehículo sin camilla',
    _ => 'Ver solo: $label',
  };

  GrupoPlanificacion? get _grupo => switch (this) {
    sinAsignar => GrupoPlanificacion.sinAsignar,
    asignados => GrupoPlanificacion.asignados,
    enCurso => GrupoPlanificacion.enCurso,
    finalizados => GrupoPlanificacion.finalizados,
    cancelados => GrupoPlanificacion.cancelados,
    _ => null,
  };

  int contar(PlanificacionAnalisis a) => switch (this) {
    urgentes => a.urgentes.length,
    conflictos => a.totalConflictos,
    _ => a.conteo[_grupo] ?? 0,
  };

  bool acepta(TrasladoEntity t, PlanificacionAnalisis a) => switch (this) {
    urgentes => a.urgentes.contains(t.id),
    conflictos => a.conflictos.containsKey(t.id),
    _ => GrupoPlanificacion.of(t) == _grupo,
  };
}

/// Pestañas de estado (Todos · Sin asignar · Asignados…) con su recuento.
/// Pulsar una filtra la rejilla; "Todos" quita el filtro.
class PlanificarEstadoTabs extends StatelessWidget {
  const PlanificarEstadoTabs({required this.analisis, required this.activo, required this.onChanged, super.key});

  final PlanificacionAnalisis analisis;
  final FiltroRapidoPlanificacion? activo;
  final ValueChanged<FiltroRapidoPlanificacion?> onChanged;

  static const List<FiltroRapidoPlanificacion> _estados = <FiltroRapidoPlanificacion>[
    FiltroRapidoPlanificacion.sinAsignar,
    FiltroRapidoPlanificacion.asignados,
    FiltroRapidoPlanificacion.enCurso,
    FiltroRapidoPlanificacion.finalizados,
    FiltroRapidoPlanificacion.cancelados,
  ];

  @override
  Widget build(BuildContext context) {
    final int total = analisis.conteo.values.fold<int>(0, (int a, int b) => a + b);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _Tab(label: 'Todos', valor: total, activo: activo == null, onTap: () => onChanged(null)),
        for (final FiltroRapidoPlanificacion f in _estados)
          _Tab(
            label: f.label,
            valor: f.contar(analisis),
            activo: activo == f,
            onTap: () => onChanged(activo == f ? null : f),
          ),
      ],
    );
  }
}

/// Pestaña: texto + recuento; la activa, subrayada en azul
class _Tab extends StatelessWidget {
  const _Tab({required this.label, required this.valor, required this.activo, required this.onTap});

  final String label;
  final int valor;
  final bool activo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color texto = activo ? AppColors.primary : (valor == 0 ? AppColors.gray400 : AppColors.gray700);
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 37,
        padding: const EdgeInsets.symmetric(horizontal: 9),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: activo ? AppColors.primary : Colors.transparent, width: 2)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              label,
              style: TextStyle(fontSize: 12.5, fontWeight: activo ? FontWeight.w600 : FontWeight.w500, color: texto),
            ),
            const SizedBox(width: 6),
            _Contador(valor: valor, activo: activo),
          ],
        ),
      ),
    );
  }
}

class _Contador extends StatelessWidget {
  const _Contador({required this.valor, required this.activo, this.color});

  final int valor;
  final bool activo;

  /// Color de aviso (urgentes / conflictos)
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final Color? c = color;
    final Color fondo = activo ? (c ?? AppColors.primary) : (c?.withValues(alpha: 0.12) ?? AppColors.gray100);
    final Color texto = activo ? Colors.white : (c ?? (valor == 0 ? AppColors.gray400 : AppColors.gray700));
    return Container(
      constraints: const BoxConstraints(minWidth: 20),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(9)),
      child: Text(
        '$valor',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: texto),
      ),
    );
  }
}

/// Avisos (urgentes, conflictos): solo aparecen si hay alguno; filtran al pulsarlos
class PlanificarAlertas extends StatelessWidget {
  const PlanificarAlertas({required this.analisis, required this.activo, required this.onChanged, super.key});

  final PlanificacionAnalisis analisis;
  final FiltroRapidoPlanificacion? activo;
  final ValueChanged<FiltroRapidoPlanificacion?> onChanged;

  @override
  Widget build(BuildContext context) {
    final List<FiltroRapidoPlanificacion> avisos = <FiltroRapidoPlanificacion>[
      for (final FiltroRapidoPlanificacion f in <FiltroRapidoPlanificacion>[
        FiltroRapidoPlanificacion.urgentes,
        FiltroRapidoPlanificacion.conflictos,
      ])
        if (f.contar(analisis) > 0 || activo == f) f,
    ];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (final FiltroRapidoPlanificacion f in avisos)
          Padding(
            padding: const EdgeInsets.only(left: 6),
            child: Tooltip(
              message: f.tooltip,
              child: InkWell(
                onTap: () => onChanged(activo == f ? null : f),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  height: 26,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: activo == f ? f.color.withValues(alpha: 0.12) : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: f.color.withValues(alpha: activo == f ? 1 : 0.45)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(f.icon, size: 14, color: f.color),
                      const SizedBox(width: 5),
                      Text(
                        f.label,
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: f.color),
                      ),
                      const SizedBox(width: 5),
                      _Contador(valor: f.contar(analisis), activo: activo == f, color: f.color),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
