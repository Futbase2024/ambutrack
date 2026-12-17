import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/services/geocoding_service.dart';
import 'package:ambutrack_web/core/services/routing_service.dart';
import 'package:ambutrack_web/core/services/ruta_service.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/bloc/trafico_diario_bloc.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/bloc/trafico_diario_state.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/models/traslado_con_ruta_info.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/calculador_ruta_traslados.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/domicilios_guardados.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/jornada_avisos.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/jornada_conductor_loader.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/jornada_conductor_resumen.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/notificar_conductor.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificacion_analisis.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/planificar_acciones.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recurso_turno.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/jornada_conductor/jornada_contenido.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/jornada_conductor/jornada_notificar_dialog.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/jornada_conductor/jornada_pdf.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/jornada_conductor/jornada_ruta_dialog.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/ruta_compartida/ruta_compartida_apertura.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Jornada completa de un conductor de turno: datos, indicadores, línea de
/// tiempo, traslados, mapa, fichaje y alertas.
///
/// Escucha el [TraficoDiarioBloc] de la planificación: lo que se cambie
/// (desasignar, reasignar) se ve al momento.
class JornadaConductorDialog extends StatefulWidget {
  const JornadaConductorDialog({
    required this.recurso,
    required this.recursos,
    required this.dia,
    required this.ahora,
    required this.acciones,
    required this.onDetalle,
    super.key,
  });

  final RecursoTurno recurso;
  final List<RecursoTurno> recursos;
  final DateTime dia;
  final DateTime ahora;
  final PlanificarAcciones acciones;
  final ValueChanged<TrasladoEntity> onDetalle;

  static Future<void> show({
    required BuildContext context,
    required RecursoTurno recurso,
    required List<RecursoTurno> recursos,
    required DateTime dia,
    required DateTime ahora,
    required PlanificarAcciones acciones,
    required ValueChanged<TrasladoEntity> onDetalle,
  }) {
    final TraficoDiarioBloc bloc = context.read<TraficoDiarioBloc>();
    return showDialog<void>(
      context: context,
      builder: (BuildContext _) => BlocProvider<TraficoDiarioBloc>.value(
        value: bloc,
        child: JornadaConductorDialog(
          recurso: recurso,
          recursos: recursos,
          dia: dia,
          ahora: ahora,
          acciones: acciones,
          onDetalle: onDetalle,
        ),
      ),
    );
  }

  @override
  State<JornadaConductorDialog> createState() => _JornadaConductorDialogState();
}

class _JornadaConductorDialogState extends State<JornadaConductorDialog> {
  JornadaExtras? _extras;
  List<TrasladoConRutaInfo>? _ruta;
  int _rutaTotal = 0;

  /// Evita que una ruta antigua pise a una recalculada después
  int _rutaVersion = 0;

  final CalculadorRutaTraslados _calculador = CalculadorRutaTraslados(
    rutaService: getIt<RutaService>(),
    geocodingService: getIt<GeocodingService>(),
    routingService: getIt<RoutingService>(),
    domicilios: DomiciliosGuardados(),
  );

  @override
  void initState() {
    super.initState();
    _cargarExtras();
    _calcularRuta(_resumen(context.read<TraficoDiarioBloc>().state).traslados);
  }

  List<TrasladoEntity> _delDia(TraficoDiarioState state) {
    final List<TrasladoEntity> todos = state.maybeWhen(
      loaded: (List<TrasladoEntity> t, String q, String? e, String? c, bool r, bool g, DateTime? h, String? ea) => t,
      orElse: () => const <TrasladoEntity>[],
    );
    final DateTime d = widget.dia;
    return todos.where((TrasladoEntity t) {
      final DateTime? f = t.fecha;
      return f != null && f.year == d.year && f.month == d.month && f.day == d.day;
    }).toList();
  }

  JornadaConductorResumen _resumen(TraficoDiarioState state) =>
      JornadaConductorResumen.desde(recurso: widget.recurso, todos: _delDia(state));

  Future<void> _cargarExtras() async {
    final JornadaExtras e = await JornadaConductorLoader.cargar(widget.recurso, widget.dia);
    if (mounted) {
      setState(() => _extras = e);
    }
  }

  /// Vuelve a calcular la ruta con los traslados actuales (botón del mapa)
  void _recalcularRuta(List<TrasladoEntity> traslados) {
    _calcularRuta(traslados);
    setState(() {});
  }

  Future<void> _calcularRuta(List<TrasladoEntity> traslados) async {
    final int version = ++_rutaVersion;
    _ruta = null;
    _rutaTotal = traslados.length;
    final List<TrasladoConRutaInfo> ruta = await _calculador.calcular(
      traslados,
      origen: (TrasladoEntity t) => _lugar(t, origen: true),
      destino: (TrasladoEntity t) => _lugar(t, origen: false),
      descartarSinUbicar: true,
    );
    if (mounted && version == _rutaVersion) {
      setState(() => _ruta = ruta);
    }
  }

  /// Texto a geocodificar: dirección del paciente o nombre del centro + localidad
  String _lugar(TrasladoEntity t, {required bool origen}) {
    final bool domicilio = (origen ? t.tipoOrigen : t.tipoDestino) == 'domicilio_paciente';
    final String nombre = domicilio
        ? (origen ? widget.acciones.valores.domicilioOrigen(t) : widget.acciones.valores.domicilioDestino(t))
        : (origen ? widget.acciones.valores.origen(t) : widget.acciones.valores.destino(t));
    final String localidad = origen
        ? widget.acciones.valores.localidadOrigen(t)
        : widget.acciones.valores.localidadDestino(t);
    final String base = nombre.isEmpty ? ((origen ? t.origen : t.destino) ?? '') : nombre;
    return localidad.isEmpty ? base : '$base, $localidad';
  }

  void _copiarTelefono(String telefono) {
    Clipboard.setData(ClipboardData(text: telefono));
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text('Teléfono $telefono copiado')));
  }

  Future<void> _notificar() async {
    final MensajeConductor? mensaje = await JornadaNotificarDialog.show(
      context,
      nombre: widget.recurso.nombreConductor,
    );
    if (mensaje == null || !mounted) {
      return;
    }
    try {
      await NotificarConductor.enviar(
        idPersonal: widget.recurso.idConductor,
        titulo: mensaje.titulo,
        mensaje: mensaje.mensaje,
        prioridad: mensaje.prioridad.name,
      );
      if (mounted) {
        await showResultDialog(
          context: context,
          title: 'Mensaje enviado',
          message: '${widget.recurso.nombreConductor} lo recibirá en su móvil.',
          type: ResultType.success,
        );
      }
    } catch (e) {
      debugPrint('❌ Jornada: error enviando la notificación: $e');
      if (mounted) {
        await showResultDialog(
          context: context,
          title: 'No se pudo enviar',
          message: 'No se ha podido enviar el mensaje al conductor.',
          details: e.toString(),
          type: ResultType.error,
        );
      }
    }
  }

  /// Informe PDF con lo que se está viendo
  Future<void> _imprimir(JornadaConductorResumen resumen, List<AvisoJornada> avisos) async {
    try {
      await JornadaPdf(
        resumen: resumen,
        valores: widget.acciones.valores,
        dia: widget.dia,
        avisos: avisos,
        ruta: _ruta,
      ).imprimir();
    } catch (e) {
      debugPrint('❌ Jornada: error generando el informe: $e');
      if (mounted) {
        await showResultDialog(
          context: context,
          title: 'No se pudo generar el informe',
          message: 'Ha fallado la generación del PDF de la jornada.',
          details: e.toString(),
          type: ResultType.error,
        );
      }
    }
  }

  /// Informe con el estado actual (desde la ficha grande de la ruta)
  void _imprimirActual() {
    final List<TrasladoEntity> delDia = _delDia(context.read<TraficoDiarioBloc>().state);
    final JornadaConductorResumen resumen = JornadaConductorResumen.desde(recurso: widget.recurso, todos: delDia);
    _imprimir(
      resumen,
      JornadaAvisos.calcular(
        resumen: resumen,
        analisis: PlanificacionAnalisis(traslados: delDia, recursos: widget.recursos, ahora: widget.ahora),
        ahora: widget.ahora,
        extras: _extras,
      ),
    );
  }

  void _ampliarMapa() {
    final List<TrasladoConRutaInfo>? ruta = _ruta;
    if (ruta == null) {
      return;
    }
    JornadaRutaDialog.show(
      context,
      JornadaRutaDialog(
        conductor: widget.recurso.nombreConductor,
        dia: widget.dia,
        ruta: ruta,
        recorrido: _extras?.recorrido ?? const <UbicacionVehiculoEntity>[],
        ultimaUbicacion: _extras?.ultimaUbicacion,
        valores: widget.acciones.valores,
        onImprimir: _imprimirActual,
      ),
    );
  }

  /// Orden de paradas para llevar a varios pacientes a la vez
  void _rutaCompartida(List<TrasladoEntity> traslados) => RutaCompartidaApertura.abrir(
    context,
    recurso: widget.recurso,
    traslados: traslados,
    dia: widget.dia,
    ultimaUbicacion: _extras?.ultimaUbicacion,
    nombre: widget.acciones.valores.paciente,
    lugar: _lugar,
  );

  @override
  Widget build(BuildContext context) {
    final Size pantalla = MediaQuery.sizeOf(context);
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      backgroundColor: Colors.transparent,
      child: SafeArea(
        child: Container(
          width: pantalla.width.clamp(0, 1180).toDouble(),
          height: pantalla.height * 0.9,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: <BoxShadow>[
              BoxShadow(color: AppColors.gray900.withValues(alpha: 0.12), blurRadius: 16, offset: const Offset(0, 4)),
            ],
          ),
          child: BlocBuilder<TraficoDiarioBloc, TraficoDiarioState>(
            builder: (BuildContext context, TraficoDiarioState state) {
              final List<TrasladoEntity> delDia = _delDia(state);
              return JornadaContenido(
                recurso: widget.recurso,
                ahora: widget.ahora,
                resumen: JornadaConductorResumen.desde(recurso: widget.recurso, todos: delDia),
                analisis: PlanificacionAnalisis(traslados: delDia, recursos: widget.recursos, ahora: widget.ahora),
                valores: widget.acciones.valores,
                extras: _extras,
                ruta: _ruta,
                rutaTotal: _rutaTotal,
                onCerrar: () => Navigator.of(context).pop(),
                onDetalle: widget.onDetalle,
                onDesasignar: (TrasladoEntity t) => widget.acciones.desasignar(<String>[t.id]),
                onReasignar: (List<TrasladoEntity> ts) =>
                    widget.acciones.asignarConDialogo(<String>[for (final TrasladoEntity t in ts) t.id]),
                onRecalcularRuta: _recalcularRuta,
                onCopiarTelefono: _copiarTelefono,
                onNotificar: _notificar,
                onImprimir: _imprimir,
                onAmpliarMapa: _ampliarMapa,
                onRutaCompartida: _rutaCompartida,
              );
            },
          ),
        ),
      ),
    );
  }
}
