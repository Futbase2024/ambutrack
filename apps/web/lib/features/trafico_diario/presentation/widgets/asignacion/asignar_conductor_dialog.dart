import 'dart:async';
import 'dart:math' as math;

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/candidato_evaluado.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/evaluador_candidatos.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recurso_turno.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/asignacion/asignar_conductor_detalle.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/asignacion/asignar_conductor_ficha.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/asignacion/asignar_conductor_partes.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/asignacion/asignar_conductor_pie.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/asignacion/asignar_conductor_tabla.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_traslado_valores.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/utils/its_asignacion_guard.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Conductor elegido y traslados a asignarle (puede incluir la pareja ida/vuelta)
class AsignacionElegida {
  const AsignacionElegida({required this.recurso, required this.ids});

  final RecursoTurno recurso;
  final List<String> ids;
}

/// Diálogo de gestión para asignar conductor a uno o varios traslados.
///
/// Evalúa a cada conductor de turno (camilla, turno, solapes, pareja
/// ida/vuelta, continuidad, carga) y los muestra en una rejilla ordenada.
class AsignarConductorDialog extends StatefulWidget {
  const AsignarConductorDialog({
    required this.objetivos,
    required this.traslados,
    required this.recursos,
    required this.valores,
    this.vehiculosBloqueadosIts = const <String>{},
    this.puedeForzarIts = false,
    super.key,
  });

  final List<TrasladoEntity> objetivos;
  final List<TrasladoEntity> traslados;
  final List<RecursoTurno> recursos;
  final PlanificarTrasladoValores valores;

  /// Vehículos con la ITS caducada o desfavorable ("No asignable (ITS)")
  final Set<String> vehiculosBloqueadosIts;

  /// Administración puede forzarlos (con confirmación)
  final bool puedeForzarIts;

  static Future<AsignacionElegida?> show({
    required BuildContext context,
    required List<TrasladoEntity> objetivos,
    required List<TrasladoEntity> traslados,
    required List<RecursoTurno> recursos,
    required PlanificarTrasladoValores valores,
    Set<String> vehiculosBloqueadosIts = const <String>{},
    bool puedeForzarIts = false,
  }) {
    return showDialog<AsignacionElegida>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) => AsignarConductorDialog(
        objetivos: objetivos,
        traslados: traslados,
        recursos: recursos,
        valores: valores,
        vehiculosBloqueadosIts: vehiculosBloqueadosIts,
        puedeForzarIts: puedeForzarIts,
      ),
    );
  }

  @override
  State<AsignarConductorDialog> createState() => _AsignarConductorDialogState();
}

class _AsignarConductorDialogState extends State<AsignarConductorDialog> {
  static const Duration _dobleClic = Duration(milliseconds: 400);

  late final EvaluadorCandidatos _evaluador;
  late final EvaluacionAsignacion _evaluacion;
  final TextEditingController _busqueda = TextEditingController();
  final Map<String, GlobalKey> _keys = <String, GlobalKey>{};
  String? _seleccionado;
  bool _verNoAptos = false;
  bool _incluirPareja = false;
  bool _cerrado = false;
  (String, DateTime)? _ultimoClic;

  @override
  void initState() {
    super.initState();
    _evaluador = EvaluadorCandidatos(
      objetivos: widget.objetivos,
      traslados: widget.traslados,
      localidadOrigen: widget.valores.localidadOrigen,
      localidadDestino: widget.valores.localidadDestino,
      vehiculosBloqueadosIts: widget.vehiculosBloqueadosIts,
      puedeForzarIts: widget.puedeForzarIts,
    );
    _evaluacion = _evaluador.evaluar(widget.recursos);
    _seleccionado = _navegables.where((CandidatoEvaluado c) => !c.esActual).firstOrNull?.idConductor;
    _busqueda.addListener(_onBusqueda);
  }

  @override
  void dispose() {
    _busqueda
      ..removeListener(_onBusqueda)
      ..dispose();
    super.dispose();
  }

  int get _noAptos => _evaluacion.candidatos.where((CandidatoEvaluado c) => !c.seleccionable).length;

  List<CandidatoEvaluado> get _visibles {
    final String q = _busqueda.text.trim().toLowerCase();
    return _evaluacion.candidatos.where((CandidatoEvaluado c) {
      final bool coincide =
          q.isEmpty ||
          c.recurso.nombreConductor.toLowerCase().contains(q) ||
          c.recurso.matricula.toLowerCase().contains(q);
      return coincide && (_verNoAptos || c.seleccionable);
    }).toList();
  }

  /// Los que se pueden recorrer con las flechas (en el orden mostrado)
  List<CandidatoEvaluado> get _navegables => _visibles.where((CandidatoEvaluado c) => c.seleccionable).toList();

  CandidatoEvaluado? get _candidato =>
      _evaluacion.candidatos.where((CandidatoEvaluado c) => c.idConductor == _seleccionado).firstOrNull;

  void _onBusqueda() {
    setState(() {
      final List<CandidatoEvaluado> nav = _navegables;
      if (!nav.any((CandidatoEvaluado c) => c.idConductor == _seleccionado)) {
        _seleccionado = nav.firstOrNull?.idConductor;
      }
    });
  }

  void _toggleNoAptos(bool v) => setState(() => _verNoAptos = v);

  void _setIncluirPareja(bool v) => setState(() => _incluirPareja = v);

  void _mover(int delta) {
    final List<CandidatoEvaluado> nav = _navegables;
    if (nav.isEmpty) {
      return;
    }
    final int actual = nav.indexWhere((CandidatoEvaluado c) => c.idConductor == _seleccionado);
    final int siguiente = actual < 0 ? 0 : (actual + delta).clamp(0, nav.length - 1);
    setState(() => _seleccionado = nav[siguiente].idConductor);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final BuildContext? ctx = _keys[_seleccionado]?.currentContext;
      if (ctx != null && ctx.mounted) {
        Scrollable.ensureVisible(ctx, alignment: 0.5, duration: const Duration(milliseconds: 120));
      }
    });
  }

  void _onTap(CandidatoEvaluado c) {
    final DateTime ahora = DateTime.now();
    final (String, DateTime)? previo = _ultimoClic;
    _ultimoClic = (c.idConductor, ahora);
    if (previo != null && previo.$1 == c.idConductor && ahora.difference(previo.$2) < _dobleClic) {
      _asignar();
      return;
    }
    setState(() => _seleccionado = c.idConductor);
  }

  void _asignar() {
    final CandidatoEvaluado? c = _candidato;
    if (_cerrado || c == null || !c.seleccionable) {
      return;
    }
    if (c.forzarIts) {
      unawaited(_confirmarItsYAsignar(c));
      return;
    }
    _cerrar(c);
  }

  /// Vehículo con la ITS bloqueante: administración confirma antes de forzar
  Future<void> _confirmarItsYAsignar(CandidatoEvaluado c) async {
    _cerrado = true;
    final bool ok = await ItsAsignacionGuard.confirmarForzado(context, matricula: c.recurso.matricula);
    if (!mounted) {
      return;
    }
    if (ok) {
      _cerrar(c);
    } else {
      _cerrado = false;
    }
  }

  void _cerrar(CandidatoEvaluado c) {
    _cerrado = true;
    final TrasladoEntity? pareja = _evaluacion.parejaSugerida;
    Navigator.of(context).pop(
      AsignacionElegida(
        recurso: c.recurso,
        ids: <String>[
          for (final TrasladoEntity t in widget.objetivos) t.id,
          if (pareja != null && _incluirPareja) pareja.id,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Size pantalla = MediaQuery.sizeOf(context);
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.arrowDown): () => _mover(1),
        const SingleActivator(LogicalKeyboardKey.arrowUp): () => _mover(-1),
        const SingleActivator(LogicalKeyboardKey.enter): _asignar,
        const SingleActivator(LogicalKeyboardKey.numpadEnter): _asignar,
        const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.of(context).pop(),
      },
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        backgroundColor: Colors.white,
        clipBehavior: Clip.antiAlias,
        insetPadding: const EdgeInsets.all(32),
        child: SafeArea(
          child: SizedBox(
            width: math.min(1080, pantalla.width - 64),
            height: math.min(760, pantalla.height * 0.9),
            child: _Contenido(estado: this),
          ),
        ),
      ),
    );
  }
}

/// Cuerpo del diálogo (lee el estado del diálogo)
class _Contenido extends StatelessWidget {
  const _Contenido({required this.estado});

  final _AsignarConductorDialogState estado;

  @override
  Widget build(BuildContext context) {
    final _AsignarConductorDialogState s = estado;
    final AsignarConductorDialog w = s.widget;
    final List<CandidatoEvaluado> visibles = s._visibles;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        AsignarConductorTitulo(total: w.objetivos.length, onCerrar: () => Navigator.of(context).pop()),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                FichaAsignacion(objetivos: w.objetivos, valores: w.valores),
                for (final String aviso in s._evaluacion.avisosGenerales) AsignarConductorAviso(texto: aviso),
                const SizedBox(height: 14),
                AsignarConductorHerramientas(
                  busqueda: s._busqueda,
                  candidatos: s._evaluacion.candidatos,
                  noAptos: s._noAptos,
                  verNoAptos: s._verNoAptos,
                  onVerNoAptos: s._toggleNoAptos,
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: AsignarConductorTabla(
                    candidatos: visibles,
                    seleccionado: s._seleccionado,
                    onTap: s._onTap,
                    keys: s._keys,
                    objetivos: w.objetivos,
                    evaluador: s._evaluador,
                    vacio: s._evaluacion.candidatos.isEmpty
                        ? 'No hay conductores con turno y vehículo este día'
                        : 'Ningún conductor coincide con el filtro',
                  ),
                ),
                const SizedBox(height: 10),
                AsignarConductorDetalle(candidato: s._candidato, valores: w.valores),
              ],
            ),
          ),
        ),
        AsignarConductorPie(
          candidato: s._candidato,
          pareja: s._evaluacion.parejaSugerida,
          incluirPareja: s._incluirPareja,
          onIncluirPareja: s._setIncluirPareja,
          onCancelar: () => Navigator.of(context).pop(),
          onAsignar: s._asignar,
        ),
      ],
    );
  }
}
