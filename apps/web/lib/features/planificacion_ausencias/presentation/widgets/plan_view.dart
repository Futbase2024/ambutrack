import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/ausencias/presentation/bloc/ausencias_bloc.dart';
import 'package:ambutrack_web/features/ausencias/presentation/bloc/ausencias_event.dart';
import 'package:ambutrack_web/features/ausencias/presentation/bloc/ausencias_state.dart';
import 'package:ambutrack_web/features/personal/domain/entities/personal_entity.dart';
import 'package:ambutrack_web/features/personal/domain/repositories/personal_repository.dart';
import 'package:ambutrack_web/features/planificacion_ausencias/presentation/models/plan_franja.dart';
import 'package:ambutrack_web/features/planificacion_ausencias/presentation/plan_acciones.dart';
import 'package:ambutrack_web/features/planificacion_ausencias/presentation/widgets/plan_cabecera.dart';
import 'package:ambutrack_web/features/planificacion_ausencias/presentation/widgets/plan_gantt.dart';
import 'package:ambutrack_web/features/planificacion_ausencias/presentation/widgets/plan_pendientes_panel.dart';
import 'package:ambutrack_web/features/vacaciones/presentation/bloc/vacaciones_bloc.dart';
import 'package:ambutrack_web/features/vacaciones/presentation/bloc/vacaciones_event.dart';
import 'package:ambutrack_web/features/vacaciones/presentation/bloc/vacaciones_state.dart';
import 'package:ambutrack_web/features/vehiculos/widgets/gestion/flota_gestion_common.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Planificación: Gantt mensual de vacaciones y ausencias + solicitudes pendientes
class PlanView extends StatefulWidget {
  const PlanView({super.key});

  @override
  State<PlanView> createState() => _PlanViewState();
}

class _PlanViewState extends State<PlanView> {
  final TextEditingController _busqueda = TextEditingController();
  DateTime _mes = DateTime(DateTime.now().year, DateTime.now().month);
  Map<String, PersonalEntity> _personal = <String, PersonalEntity>{};

  @override
  void initState() {
    super.initState();
    _busqueda.addListener(() => setState(() {}));
    _cargarPersonal();
  }

  @override
  void dispose() {
    _busqueda.dispose();
    super.dispose();
  }

  Future<void> _cargarPersonal() async {
    try {
      final List<PersonalEntity> lista = await getIt<PersonalRepository>().getAll();
      if (mounted) {
        setState(() => _personal = <String, PersonalEntity>{for (final PersonalEntity p in lista) p.id: p});
      }
    } catch (e) {
      debugPrint('❌ Planificación: error al cargar personal - $e');
    }
  }

  void _recargar() {
    context.read<VacacionesBloc>().add(const VacacionesLoadRequested());
    context.read<AusenciasBloc>().add(const AusenciasLoadRequested());
    _cargarPersonal();
  }

  @override
  Widget build(BuildContext context) {
    final VacacionesState vs = context.watch<VacacionesBloc>().state;
    final AusenciasState aus = context.watch<AusenciasBloc>().state;
    final String? error = vs is VacacionesError ? vs.message : (aus is AusenciasError ? aus.message : null);
    if (error != null && (vs is! VacacionesLoaded || aus is! AusenciasLoaded)) {
      return FlotaLoadError(title: 'No se pudo cargar la planificación', message: error, onRetry: _recargar);
    }
    if (vs is! VacacionesLoaded || aus is! AusenciasLoaded) {
      return const Center(child: CircularProgressIndicator());
    }
    final List<PlanFranja> franjas = <PlanFranja>[
      ...franjasDeVacaciones(vs.vacaciones),
      ...franjasDeAusencias(aus.ausencias, aus.tiposAusencia),
    ];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                PlanCabecera(
                  mes: _mes,
                  leyenda: _leyenda(franjas),
                  onMes: (DateTime m) => setState(() => _mes = m),
                  busqueda: _busqueda,
                  onVacaciones: () => context.go('/personal/vacaciones'),
                  onAusencias: () => context.go('/personal/ausencias'),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: PlanGantt(
                    mes: _mes,
                    filas: _filas(franjas),
                    onTapFranja: (PlanFranja f, String nombre) => planAbrirGestion(context, f, nombre),
                  ),
                ),
              ],
            ),
          ),
        ),
        PlanPendientesPanel(
          pendientes: _pendientes(franjas),
          onAprobar: (PlanPendiente p) =>
              planResolverSolicitud(context, franja: p.franja, nombre: p.nombre, aprobar: true),
          onRechazar: (PlanPendiente p) =>
              planResolverSolicitud(context, franja: p.franja, nombre: p.nombre, aprobar: false),
          onAbrir: (PlanPendiente p) => planAbrirGestion(context, p.franja, p.nombre),
        ),
      ],
    );
  }

  /// Trabajadores con algún periodo en el mes, filtrados por la búsqueda y ordenados por nombre
  List<PlanGanttFila> _filas(List<PlanFranja> franjas) {
    final String q = _busqueda.text.trim().toUpperCase();
    final Map<String, List<PlanFranja>> porPersona = <String, List<PlanFranja>>{};
    for (final PlanFranja f in franjas.where((PlanFranja f) => f.solapaMes(_mes))) {
      porPersona.putIfAbsent(f.idPersonal, () => <PlanFranja>[]).add(f);
    }
    final List<PlanGanttFila> filas = <PlanGanttFila>[
      for (final MapEntry<String, List<PlanFranja>> e in porPersona.entries)
        PlanGanttFila(nombre: planNombre(_personal, e.key), franjas: e.value),
    ]..removeWhere((PlanGanttFila f) => q.isNotEmpty && !f.nombre.contains(q));
    return filas..sort((PlanGanttFila a, PlanGanttFila b) => a.nombre.compareTo(b.nombre));
  }

  /// Todas las solicitudes pendientes (de cualquier mes), por fecha de inicio
  List<PlanPendiente> _pendientes(List<PlanFranja> franjas) {
    final List<PlanFranja> lista = franjas.where((PlanFranja f) => f.pendiente).toList()
      ..sort((PlanFranja a, PlanFranja b) => a.inicio.compareTo(b.inicio));
    return <PlanPendiente>[
      for (final PlanFranja f in lista) PlanPendiente(franja: f, nombre: planNombre(_personal, f.idPersonal)),
    ];
  }

  /// Vacaciones siempre; tipos de ausencia solo si aparecen en el mes
  List<PlanLeyendaItem> _leyenda(List<PlanFranja> franjas) {
    final Map<String, Color> tipos = <String, Color>{};
    for (final PlanFranja f in franjas.where((PlanFranja f) => f.ausencia != null && f.solapaMes(_mes))) {
      tipos[f.etiqueta] = f.color;
    }
    return <PlanLeyendaItem>[
      const PlanLeyendaItem(etiqueta: kPlanEtiquetaVacaciones, color: AppColors.primary),
      for (final MapEntry<String, Color> t in tipos.entries) PlanLeyendaItem(etiqueta: t.key, color: t.value),
    ];
  }
}
