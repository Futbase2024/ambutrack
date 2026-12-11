import 'dart:async';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion_frame/gestion_frame.dart';
import 'package:ambutrack_web/features/servicios/servicios/domain/entities/servicio_entity.dart';
import 'package:ambutrack_web/features/servicios/servicios/presentation/bloc/servicios_bloc.dart';
import 'package:ambutrack_web/features/servicios/servicios/presentation/bloc/servicios_event.dart';
import 'package:ambutrack_web/features/servicios/servicios/presentation/bloc/servicios_state.dart';
import 'package:ambutrack_web/features/servicios/servicios/presentation/formulario/servicio_form_wizard_dialog.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/bloc/trafico_diario_bloc.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/bloc/trafico_diario_event.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/bloc/trafico_diario_state.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificacion_analisis.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificar_acciones.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificar_datos_auxiliares.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recurso_turno.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recursos_turno_loader.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_servicios_contenido.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_traslado_valores.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/servicios_header.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/trafico_error_accion_listener.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Página de planificación de servicios: asignar, desasignar, cambiar hora,
/// cancelar… los traslados del día
class PlanificarServiciosPage extends StatelessWidget {
  const PlanificarServiciosPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: <BlocProvider<dynamic>>[
        BlocProvider<ServiciosBloc>(
          create: (_) => getIt<ServiciosBloc>()..add(const ServiciosEvent.estadoFilterChanged(estado: 'ACTIVO')),
        ),
        BlocProvider<TraficoDiarioBloc>(
          create: (_) => getIt<TraficoDiarioBloc>()..add(const TraficoDiarioEvent.started()),
        ),
      ],
      child: const SafeArea(child: _PlanificarServiciosView()),
    );
  }
}

class _PlanificarServiciosView extends StatefulWidget {
  const _PlanificarServiciosView();

  @override
  State<_PlanificarServiciosView> createState() => _PlanificarServiciosViewState();
}

class _PlanificarServiciosViewState extends State<_PlanificarServiciosView> {
  static const String _prefCronograma = 'planificar_vista_cronograma';
  static const String _prefMapa = 'planificar_vista_mapa';
  static const String _prefRecursos = 'planificar_panel_recursos';

  DateTime _selectedDay = DateTime.now();
  final Set<String> _seleccionados = <String>{};
  final Map<String, ServicioEntity> _serviciosPorTraslado = <String, ServicioEntity>{};
  final PlanificarDatosAuxiliares _aux = PlanificarDatosAuxiliares();

  /// Evita pedir los traslados en cada reconstrucción
  bool _trasladosSolicitados = false;
  bool _show14DaysView = false;
  bool _cronograma = false;
  bool _mapa = false;
  bool _recursosVisibles = true;

  List<RecursoTurno> _recursos = <RecursoTurno>[];
  bool _cargandoRecursos = true;

  AccionDeshacer? _deshacer;
  Timer? _deshacerTimer;

  /// Refresca urgencias (dependen de la hora actual) cada minuto
  Timer? _reloj;
  DateTime _ahora = DateTime.now();

  @override
  void initState() {
    super.initState();
    _aux.cargar().then((_) => mounted ? setState(() {}) : null);
    _cargarRecursos();
    _cargarPreferencias();
    // Cada minuto: hora actual (urgencias, retrasos) y fichajes de los conductores
    _reloj = Timer.periodic(const Duration(minutes: 1), (_) {
      setState(() => _ahora = DateTime.now());
      unawaited(_cargarRecursos(silencioso: true));
    });
  }

  @override
  void dispose() {
    _reloj?.cancel();
    _deshacerTimer?.cancel();
    super.dispose();
  }

  Future<void> _cargarPreferencias() async {
    final SharedPreferences p = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _cronograma = p.getBool(_prefCronograma) ?? false;
        _mapa = p.getBool(_prefMapa) ?? false;
        _recursosVisibles = p.getBool(_prefRecursos) ?? true;
      });
    }
  }

  void _guardarPreferencia(String key, {required bool value}) =>
      unawaited(SharedPreferences.getInstance().then((SharedPreferences p) => p.setBool(key, value)));

  /// [silencioso]: refresco periódico, sin spinner en el panel
  Future<void> _cargarRecursos({bool silencioso = false}) async {
    if (!silencioso) {
      setState(() => _cargandoRecursos = true);
    }
    final DateTime dia = _selectedDay;
    final List<RecursoTurno> recursos = await RecursosTurnoLoader.cargar(dia);
    // El loader devuelve [] si falla: en el refresco periódico no se vacía el panel
    if (silencioso && recursos.isEmpty && _recursos.isNotEmpty) {
      return;
    }
    if (mounted && dia == _selectedDay) {
      setState(() {
        _recursos = recursos;
        _cargandoRecursos = false;
      });
    }
  }

  void _registrarDeshacer(AccionDeshacer? accion) {
    _deshacerTimer?.cancel();
    setState(() => _deshacer = accion);
    if (accion != null) {
      _deshacerTimer = Timer(const Duration(seconds: 15), () => mounted ? setState(() => _deshacer = null) : null);
    }
  }

  /// Pide los traslados del día a partir de los servicios activos
  void _cargarTraslados(BuildContext context, ServiciosState serviciosState, DateTime dia) {
    final List<ServicioEntity> servicios = _servicios(serviciosState);
    if (servicios.isEmpty) {
      return;
    }
    context.read<TraficoDiarioBloc>().add(
      TraficoDiarioEvent.loadTrasladosRequested(
        idsServiciosRecurrentes: servicios.map((ServicioEntity s) => s.id).whereType<String>().toList(),
        fecha: dia,
      ),
    );
  }

  static List<ServicioEntity> _servicios(ServiciosState s) => s.maybeWhen(
    loaded: (List<ServicioEntity> servicios, String q, int? y, String? e, bool r, ServicioEntity? sel, bool d) =>
        servicios,
    orElse: () => const <ServicioEntity>[],
  );

  void _cambiarDia(BuildContext context, ServiciosState serviciosState, DateTime dia) {
    setState(() {
      _selectedDay = dia;
      _seleccionados.clear();
      _deshacer = null;
    });
    _cargarTraslados(context, serviciosState, dia);
    _cargarRecursos();
  }

  Future<void> _editarServicio(BuildContext parentContext, ServicioEntity servicio) async {
    final ServiciosBloc bloc = parentContext.read<ServiciosBloc>();
    await showDialog<void>(
      context: parentContext,
      barrierDismissible: false,
      builder: (_) => ServicioFormWizardDialog(servicio: servicio, paciente: servicio.paciente),
    );
    if (mounted) {
      _trasladosSolicitados = false;
      bloc.add(const ServiciosEvent.estadoFilterChanged(estado: 'ACTIVO'));
    }
  }

  void _solicitarTrasladosSiFalta(BuildContext context, ServiciosState serviciosState) {
    if (_trasladosSolicitados || _servicios(serviciosState).isEmpty) {
      return;
    }
    _trasladosSolicitados = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && context.mounted) {
        _cargarTraslados(context, serviciosState, _selectedDay);
      }
    });
  }

  /// Traslados del día seleccionado y relación traslado → servicio
  List<TrasladoEntity> _trasladosDelDia(TraficoDiarioState state, List<ServicioEntity> servicios) {
    final List<TrasladoEntity> todos = state.maybeWhen(
      loaded: (List<TrasladoEntity> t, String q, String? e, String? c, bool r, bool g, DateTime? h, String? ea) => t,
      orElse: () => const <TrasladoEntity>[],
    );
    final Map<String, ServicioEntity> porId = <String, ServicioEntity>{
      for (final ServicioEntity s in servicios)
        if (s.id != null) s.id!: s,
    };
    _serviciosPorTraslado
      ..clear()
      ..addAll(<String, ServicioEntity>{
        for (final TrasladoEntity t in todos)
          if (porId.containsKey(t.idServicio)) t.id: porId[t.idServicio]!,
      });
    final DateTime d = _selectedDay;
    return todos.where((TrasladoEntity t) {
      final DateTime? f = t.fecha;
      return f != null && f.year == d.year && f.month == d.month && f.day == d.day;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ServiciosBloc, ServiciosState>(
      builder: (BuildContext context, ServiciosState serviciosState) {
        _solicitarTrasladosSiFalta(context, serviciosState);
        return BlocBuilder<TraficoDiarioBloc, TraficoDiarioState>(
          builder: (BuildContext context, TraficoDiarioState state) {
            final List<TrasladoEntity> traslados = _trasladosDelDia(state, _servicios(serviciosState));
            final DateTime? generadosHasta = state.maybeWhen(
              loaded: (List<TrasladoEntity> t, String q, String? e, String? c, bool r, bool g, DateTime? h, String? x) =>
                  h,
              orElse: () => null,
            );
            final PlanificacionAnalisis analisis = PlanificacionAnalisis(
              traslados: traslados,
              recursos: _recursos,
              ahora: _ahora,
            );
            final PlanificarAcciones acciones = PlanificarAcciones(
              context: context,
              traslados: traslados,
              recursos: _recursos,
              seleccionados: _seleccionados,
              serviciosPorTraslado: _serviciosPorTraslado,
              valores: PlanificarTrasladoValores(
                serviciosPorTraslado: _serviciosPorTraslado,
                localidadesPorId: _aux.localidadesPorId,
                personalPorId: _aux.personalPorId,
                localidadesPorNombreHospital: _aux.localidadesPorNombreHospital,
              ),
              onSelectionChanged: _setSeleccion,
              onDeshacer: _registrarDeshacer,
            );
            return TraficoErrorAccionListener(
              child: CallbackShortcuts(
              bindings: <ShortcutActivator, VoidCallback>{
                const SingleActivator(LogicalKeyboardKey.keyZ, control: true): () => _deshacer?.deshacer(),
                const SingleActivator(LogicalKeyboardKey.keyZ, meta: true): () => _deshacer?.deshacer(),
              },
              child: Scaffold(
                backgroundColor: AppColors.backgroundLight,
                body: GestionFrame(
                  toolbar: ServiciosHeader(
                    selectedDay: _selectedDay,
                    show14DaysView: _show14DaysView,
                    onToggle14DaysView: () => setState(() => _show14DaysView = !_show14DaysView),
                    onDayChanged: (DateTime dia) => _cambiarDia(context, serviciosState, dia),
                    cronograma: _cronograma,
                    onToggleCronograma: () {
                      setState(() => _cronograma = !_cronograma);
                      _guardarPreferencia(_prefCronograma, value: _cronograma);
                    },
                    mapa: _mapa,
                    onToggleMapa: () {
                      setState(() => _mapa = !_mapa);
                      _guardarPreferencia(_prefMapa, value: _mapa);
                    },
                    recursosVisibles: _recursosVisibles,
                    onToggleRecursos: _toggleRecursos,
                  ),
                  statusBar: PlanificarServiciosStatusBar(
                    trasladosDelDia: traslados.length,
                    seleccionados: _seleccionados.length,
                    sinAsignar: analisis.conteo[GrupoPlanificacion.sinAsignar] ?? 0,
                    urgentes: analisis.urgentes.length,
                    conflictos: analisis.totalConflictos,
                    trasladosGeneradosHasta: generadosHasta,
                  ),
                  content: PlanificarServiciosContenido(
                    traslados: traslados,
                    selectedDay: _selectedDay,
                    ahora: _ahora,
                    show14DaysView: _show14DaysView,
                    cronograma: _cronograma,
                    mapa: _mapa,
                    recursosVisibles: _recursosVisibles,
                    recursos: _recursos,
                    cargandoRecursos: _cargandoRecursos,
                    seleccionados: _seleccionados,
                    serviciosPorTraslado: _serviciosPorTraslado,
                    aux: _aux,
                    analisis: analisis,
                    acciones: acciones,
                    deshacer: _deshacer,
                    onCerrarDeshacer: () => _registrarDeshacer(null),
                    onSelectionChanged: _setSeleccion,
                    onDaySelected: (DateTime dia) => _cambiarDia(context, serviciosState, dia),
                    onRecargarRecursos: _cargarRecursos,
                    onToggleRecursos: _toggleRecursos,
                    onEditarServicio: (ServicioEntity s) => _editarServicio(context, s),
                  ),
                ),
              ),
              ),
            );
          },
        );
      },
    );
  }

  void _setSeleccion(Set<String> ids) => setState(() {
    _seleccionados
      ..clear()
      ..addAll(ids);
  });

  void _toggleRecursos() {
    setState(() => _recursosVisibles = !_recursosVisibles);
    _guardarPreferencia(_prefRecursos, value: _recursosVisibles);
  }
}
