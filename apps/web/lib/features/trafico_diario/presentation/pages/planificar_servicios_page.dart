import 'dart:async';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/layout/shell/shell_preferences.dart';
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
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificar_vista_prefs.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recurso_turno.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recursos_turno_loader.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_servicios_contenido.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_traslado_valores.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/servicios_header.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/trafico_error_accion_listener.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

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
  DateTime _selectedDay = DateTime.now();
  final Set<String> _seleccionados = <String>{};
  final Map<String, ServicioEntity> _serviciosPorTraslado = <String, ServicioEntity>{};
  final PlanificarDatosAuxiliares _aux = PlanificarDatosAuxiliares();

  /// Evita pedir los traslados en cada reconstrucción
  bool _trasladosSolicitados = false;
  bool _show14DaysView = false;

  /// Contrato por el que se filtran los traslados ('' = todos)
  String _contratoId = '';
  PlanificarVistaPrefs _vista = const PlanificarVistaPrefs();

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
    PlanificarVistaPrefs.cargar().then((PlanificarVistaPrefs v) => mounted ? setState(() => _vista = v) : null);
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
    // La pantalla completa es solo de esta pantalla: se quita al salir (tras
    // el frame, porque el shell se reconstruye al cambiar)
    if (ShellPreferences.instance.pantallaCompleta) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => ShellPreferences.instance.setPantallaCompleta(value: false),
      );
    }
    super.dispose();
  }

  void _togglePantallaCompleta() => setState(
    () => ShellPreferences.instance.setPantallaCompleta(value: !ShellPreferences.instance.pantallaCompleta),
  );

  void _salirPantallaCompleta() {
    if (ShellPreferences.instance.pantallaCompleta) {
      _togglePantallaCompleta();
    }
  }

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
      final bool delDia = f != null && f.year == d.year && f.month == d.month && f.day == d.day;
      final String? contrato = t.contratoId ?? _serviciosPorTraslado[t.id]?.contratoId;
      return delDia && (_contratoId.isEmpty || contrato == _contratoId);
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
                const SingleActivator(LogicalKeyboardKey.escape): _salirPantallaCompleta,
              },
              child: Scaffold(
                backgroundColor: AppColors.backgroundLight,
                body: GestionFrame(
                  margin: const EdgeInsets.all(6),
                  contentPadding: const EdgeInsets.all(4),
                  content: PlanificarServiciosContenido(
                    traslados: traslados,
                    selectedDay: _selectedDay,
                    ahora: _ahora,
                    show14DaysView: _show14DaysView,
                    cronograma: _vista.cronograma,
                    mapa: _vista.mapa,
                    posicionPanel: _vista.posicionPanel,
                    alturaPanel: _vista.alturaPanel,
                    recursos: _recursos,
                    cargandoRecursos: _cargandoRecursos,
                    seleccionados: _seleccionados,
                    serviciosPorTraslado: _serviciosPorTraslado,
                    aux: _aux,
                    analisis: analisis,
                    acciones: acciones,
                    deshacer: _deshacer,
                    barraInicio: PlanificarBarraFecha(
                      selectedDay: _selectedDay,
                      onDayChanged: (DateTime dia) => _cambiarDia(context, serviciosState, dia),
                      contratoId: _contratoId,
                      contratos: _aux.contratos,
                      hospitalesPorId: _aux.hospitalesPorId,
                      onContratoChanged: (String id) => setState(() {
                        _contratoId = id;
                        _seleccionados.clear();
                      }),
                    ),
                    barraFin: _barraAcciones(),
                    onCerrarDeshacer: () => _registrarDeshacer(null),
                    onSelectionChanged: _setSeleccion,
                    onDaySelected: (DateTime dia) => _cambiarDia(context, serviciosState, dia),
                    onRecargarRecursos: _cargarRecursos,
                    onPosicionPanel: (PosicionPanelRecursos p) => setState(() => _vista = _vista.conPosicionPanel(p)),
                    onAlturaPanel: (double h) => setState(() => _vista = _vista.conAlturaPanel(h)),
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

  /// Acciones de la barra (vistas, panel, pantalla completa, generar)
  PlanificarBarraAcciones _barraAcciones() => PlanificarBarraAcciones(
    show14DaysView: _show14DaysView,
    onToggle14DaysView: () => setState(() => _show14DaysView = !_show14DaysView),
    cronograma: _vista.cronograma,
    onToggleCronograma: () => setState(() => _vista = _vista.conCronograma(value: !_vista.cronograma)),
    mapa: _vista.mapa,
    onToggleMapa: () => setState(() => _vista = _vista.conMapa(value: !_vista.mapa)),
    posicionPanel: _vista.posicionPanel,
    onPosicionPanel: (PosicionPanelRecursos p) => setState(() => _vista = _vista.conPosicionPanel(p)),
    pantallaCompleta: ShellPreferences.instance.pantallaCompleta,
    onTogglePantallaCompleta: _togglePantallaCompleta,
  );

}
