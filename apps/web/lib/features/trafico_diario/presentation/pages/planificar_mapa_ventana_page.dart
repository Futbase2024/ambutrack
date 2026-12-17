import 'dart:async';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/servicios/servicios/domain/entities/servicio_entity.dart';
import 'package:ambutrack_web/features/servicios/servicios/presentation/bloc/servicios_bloc.dart';
import 'package:ambutrack_web/features/servicios/servicios/presentation/bloc/servicios_event.dart';
import 'package:ambutrack_web/features/servicios/servicios/presentation/bloc/servicios_state.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/bloc/trafico_diario_bloc.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/bloc/trafico_diario_event.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/bloc/trafico_diario_state.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/mapa_ventana_canal.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificacion_analisis.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificar_datos_auxiliares.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recurso_turno.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recursos_turno_loader.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/traslados_del_dia.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_mapa.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_mapa_ventana_cabecera.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_traslado_valores.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/traslado_row_builder.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Mapa de la planificación en una ventana aparte (para un segundo monitor).
///
/// Carga sus propios datos (con tiempo real) y sigue a la ventana principal:
/// mismo día y mismos traslados visibles según sus filtros.
class PlanificarMapaVentanaPage extends StatelessWidget {
  const PlanificarMapaVentanaPage({super.key});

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
      child: const _MapaVentanaView(),
    );
  }
}

class _MapaVentanaView extends StatefulWidget {
  const _MapaVentanaView();

  @override
  State<_MapaVentanaView> createState() => _MapaVentanaViewState();
}

class _MapaVentanaViewState extends State<_MapaVentanaView> {
  DateTime _dia = DateTime.now();

  /// Traslados visibles en la ventana principal (null = aún sin noticias: todo el día)
  Set<String>? _ids;
  bool _marcados = false;
  bool _solicitados = false;
  final Map<String, ServicioEntity> _serviciosPorTraslado = <String, ServicioEntity>{};
  final PlanificarDatosAuxiliares _aux = PlanificarDatosAuxiliares();
  List<RecursoTurno> _recursos = <RecursoTurno>[];
  DateTime _ahora = DateTime.now();
  Timer? _reloj;
  late final MapaVentanaCanal _canal = MapaVentanaCanal(onEstado: _alEstado);

  @override
  void initState() {
    super.initState();
    SystemChrome.setApplicationSwitcherDescription(
      const ApplicationSwitcherDescription(label: 'Mapa · Planificar Servicios'),
    );
    _aux.cargar().then((_) => mounted ? setState(() {}) : null);
    unawaited(_cargarRecursos());
    _canal.saludar();
    _reloj = Timer.periodic(const Duration(minutes: 1), (_) {
      setState(() => _ahora = DateTime.now());
      unawaited(_cargarRecursos());
    });
  }

  @override
  void dispose() {
    _reloj?.cancel();
    _canal.cerrar();
    super.dispose();
  }

  void _alEstado(EstadoMapaVentana e) {
    if (!mounted) {
      return;
    }
    final bool otroDia = !DateUtils.isSameDay(e.dia, _dia);
    setState(() {
      _ids = e.ids.toSet();
      _marcados = e.marcados;
      if (otroDia) {
        _dia = e.dia;
        _solicitados = false;
      }
    });
    if (otroDia) {
      unawaited(_cargarRecursos());
    }
  }

  Future<void> _cargarRecursos() async {
    final DateTime dia = _dia;
    final List<RecursoTurno> r = await RecursosTurnoLoader.cargar(dia);
    if (mounted && DateUtils.isSameDay(dia, _dia) && (r.isNotEmpty || _recursos.isEmpty)) {
      setState(() => _recursos = r);
    }
  }

  void _solicitarSiFalta(BuildContext context, ServiciosState s) {
    final List<ServicioEntity> servicios = serviciosCargados(s);
    if (_solicitados || servicios.isEmpty) {
      return;
    }
    _solicitados = true;
    final DateTime dia = _dia;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && context.mounted) {
        context.read<TraficoDiarioBloc>().add(
          TraficoDiarioEvent.loadTrasladosRequested(
            idsServiciosRecurrentes: servicios.map((ServicioEntity x) => x.id).whereType<String>().toList(),
            fecha: dia,
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ServiciosBloc, ServiciosState>(
      builder: (BuildContext context, ServiciosState serviciosState) {
        _solicitarSiFalta(context, serviciosState);
        return BlocBuilder<TraficoDiarioBloc, TraficoDiarioState>(
          builder: (BuildContext context, TraficoDiarioState state) {
            final List<TrasladoEntity> delDia = trasladosDelDia(
              state: state,
              servicios: serviciosCargados(serviciosState),
              dia: _dia,
              serviciosPorTraslado: _serviciosPorTraslado,
            );
            final Set<String>? ids = _ids;
            final List<TrasladoEntity> traslados =
                ids == null ? delDia : delDia.where((TrasladoEntity t) => ids.contains(t.id)).toList();
            return Scaffold(
              backgroundColor: AppColors.backgroundLight,
              body: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      MapaVentanaCabecera(dia: _dia, sincronizado: ids != null, total: traslados.length),
                      const SizedBox(height: 8),
                      Expanded(
                        child: _MapaVentanaMapa(
                          traslados: traslados,
                          recursos: _recursos,
                          aux: _aux,
                          serviciosPorTraslado: _serviciosPorTraslado,
                          ahora: _ahora,
                          dia: _dia,
                          soloMarcados: _marcados,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

/// El mapa de planificación con los datos de esta ventana (el detalle se abre aquí mismo)
class _MapaVentanaMapa extends StatelessWidget {
  const _MapaVentanaMapa({
    required this.traslados,
    required this.recursos,
    required this.aux,
    required this.serviciosPorTraslado,
    required this.ahora,
    required this.dia,
    required this.soloMarcados,
  });

  final List<TrasladoEntity> traslados;
  final List<RecursoTurno> recursos;
  final PlanificarDatosAuxiliares aux;
  final Map<String, ServicioEntity> serviciosPorTraslado;
  final DateTime ahora;
  final DateTime dia;
  final bool soloMarcados;

  @override
  Widget build(BuildContext context) {
    return PlanificarMapa(
      traslados: traslados,
      analisis: PlanificacionAnalisis(traslados: traslados, recursos: recursos, ahora: ahora),
      valores: PlanificarTrasladoValores(
        serviciosPorTraslado: serviciosPorTraslado,
        localidadesPorId: aux.localidadesPorId,
        personalPorId: aux.personalPorId,
        localidadesPorNombreHospital: aux.localidadesPorNombreHospital,
      ),
      coordenadasCentros: aux.coordenadasCentros,
      recursos: recursos,
      dia: dia,
      soloMarcados: soloMarcados,
      onDetalle: TrasladoRowBuilder(
        serviciosPorTraslado: serviciosPorTraslado,
        localidadesPorId: aux.localidadesPorId,
        personalPorId: aux.personalPorId,
        localidadesPorNombreHospital: aux.localidadesPorNombreHospital,
        trasladosSeleccionados: const <String>{},
        context: context,
      ).mostrarDetalles,
    );
  }
}
