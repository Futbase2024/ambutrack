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
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/mapa_ventana_canal.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificacion_analisis.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificar_acciones.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificar_datos_auxiliares.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificar_filtros.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificar_vista_prefs.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recurso_turno.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recursos_turno_loader.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/traslados_del_dia.dart';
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

  /// Filtros de la tabla que también usa el mapa (no se pierden al cambiar de vista)
  PlanificarFiltros _filtros = const PlanificarFiltros();

  List<RecursoTurno> _recursos = <RecursoTurno>[];
  bool _cargandoRecursos = true;

  AccionDeshacer? _deshacer;
  Timer? _deshacerTimer;

  /// Mapa ampliado a toda la página (sin panel de conductores ni 14 días)
  bool _mapaAmpliado = false;

  /// Mapa en otra ventana del navegador: se le envían el día y los traslados visibles
  late final PublicadorMapaVentana _ventanaMapa = PublicadorMapaVentana(
    onRepublicar: () => mounted ? setState(() {}) : null,
  );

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
    _ventanaMapa.cerrar();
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
    final List<ServicioEntity> servicios = serviciosCargados(serviciosState);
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
    if (_trasladosSolicitados || serviciosCargados(serviciosState).isEmpty) {
      return;
    }
    _trasladosSolicitados = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && context.mounted) {
        _cargarTraslados(context, serviciosState, _selectedDay);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ServiciosBloc, ServiciosState>(
      builder: (BuildContext context, ServiciosState serviciosState) {
        _solicitarTrasladosSiFalta(context, serviciosState);
        return BlocBuilder<TraficoDiarioBloc, TraficoDiarioState>(
          builder: (BuildContext context, TraficoDiarioState state) {
            final List<TrasladoEntity> traslados = trasladosDelDia(
              state: state,
              servicios: serviciosCargados(serviciosState),
              dia: _selectedDay,
              serviciosPorTraslado: _serviciosPorTraslado,
              contratoId: _contratoId,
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
            _ventanaMapa.publicar(
              _selectedDay,
              () => _idsVisibles(traslados, acciones, analisis),
              marcados: _seleccionados.isNotEmpty,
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
                    mapaAmpliado: _mapaAmpliado,
                    onMapaAmpliado: () => setState(() => _mapaAmpliado = !_mapaAmpliado),
                    onMapaVentana: _ventanaMapa.abrir,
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
                    filtros: _filtros,
                    onFiltros: (PlanificarFiltros f) => setState(() => _filtros = f),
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

  /// Traslados que se ven con los filtros actuales (los que muestra el mapa)
  List<String> _idsVisibles(List<TrasladoEntity> t, PlanificarAcciones acciones, PlanificacionAnalisis analisis) =>
      _filtros
          .aplicar(t, columnasFiltroPlanificacion(acciones.valores, analisis), analisis)
          // Si hay marcados en la tabla, el mapa en ventana muestra solo esos
          .where((TrasladoEntity x) => _seleccionados.isEmpty || _seleccionados.contains(x.id))
          .map((TrasladoEntity x) => x.id)
          .toList();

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
