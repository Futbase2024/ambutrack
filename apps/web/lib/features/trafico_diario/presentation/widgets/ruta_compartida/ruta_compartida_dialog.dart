import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/core/widgets/loading/app_loading_indicator.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recurso_turno.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/calculo_ruta_compartida.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/ruta_compartida_modelos.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/ruta_compartida/ruta_compartida_mapa.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/ruta_compartida/ruta_compartida_paradas.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/ruta_compartida/ruta_compartida_partes.dart';
import 'package:flutter/material.dart';

typedef CalcularRuta = Future<PropuestaRutaCompartida> Function(List<TrasladoEntity> traslados, RecursoTurno? recurso);
typedef ReordenarRuta = Future<PropuestaRutaCompartida?> Function(PropuestaRutaCompartida p, List<ParadaRuta> orden);
typedef GuardarRuta = Future<void> Function(PropuestaRutaCompartida p, RecursoTurno? recurso);

/// Propuesta de ruta compartida: paradas en orden, mapa, tiempo total, ahorro y avisos.
///
/// Se puede elegir el vehículo, quitar traslados y reordenar las paradas a mano;
/// "Aplicar" guarda el orden (y asigna, si se abrió desde el mapa con vehículo elegido).
class RutaCompartidaDialog extends StatefulWidget {
  const RutaCompartidaDialog({
    required this.titulo,
    required this.traslados,
    required this.calcular,
    required this.reordenar,
    required this.guardar,
    this.recurso,
    this.recursos = const <RecursoTurno>[],
    this.asignaAlAplicar = false,
    super.key,
  });

  final String titulo;
  final List<TrasladoEntity> traslados;
  final CalcularRuta calcular;
  final ReordenarRuta reordenar;
  final GuardarRuta guardar;
  final RecursoTurno? recurso;

  /// Vehículos que se pueden elegir (vacío = vehículo fijo)
  final List<RecursoTurno> recursos;
  final bool asignaAlAplicar;

  static Future<void> show(BuildContext context, RutaCompartidaDialog dialog) {
    return showDialog<void>(context: context, barrierDismissible: false, builder: (BuildContext _) => dialog);
  }

  @override
  State<RutaCompartidaDialog> createState() => _RutaCompartidaDialogState();
}

class _RutaCompartidaDialogState extends State<RutaCompartidaDialog> {
  late List<TrasladoEntity> _traslados = List<TrasladoEntity>.of(widget.traslados);
  late RecursoTurno? _recurso = widget.recurso;
  late Future<PropuestaRutaCompartida> _propuesta = widget.calcular(_traslados, _recurso);
  bool _guardando = false;

  void _recalcular() => setState(() => _propuesta = widget.calcular(_traslados, _recurso));

  void _cambiarRecurso(RecursoTurno? r) {
    _recurso = r;
    _recalcular();
  }

  void _quitar(String trasladoId) {
    _traslados = _traslados.where((TrasladoEntity t) => t.id != trasladoId).toList();
    _recalcular();
  }

  Future<void> _reordenar(PropuestaRutaCompartida actual, List<ParadaRuta> orden) async {
    final PropuestaRutaCompartida? nueva = await widget.reordenar(actual, orden);
    if (!mounted) {
      return;
    }
    if (nueva == null) {
      await showResultDialog(
        context: context,
        title: 'Orden no válido',
        message: 'Un paciente no se puede dejar antes de recogerlo. Se mantiene el orden anterior.',
        type: ResultType.warning,
      );
      return;
    }
    setState(() => _propuesta = Future<PropuestaRutaCompartida>.value(nueva));
  }

  Future<void> _aplicar(PropuestaRutaCompartida p) async {
    setState(() => _guardando = true);
    try {
      await widget.guardar(p, _recurso);
      if (!mounted) {
        return;
      }
      final RecursoTurno? r = _recurso;
      await showResultDialog(
        context: context,
        title: 'Ruta guardada',
        message: 'Se ha guardado el orden de las ${p.ruta.paradas.length} paradas'
            '${widget.asignaAlAplicar && r != null ? ' y se han asignado los traslados a ${r.nombreConductor} (${r.matricula})' : ''}.',
        type: ResultType.success,
      );
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      debugPrint('❌ Ruta compartida: error al guardar: $e');
      if (mounted) {
        setState(() => _guardando = false);
        await showResultDialog(
          context: context,
          title: 'No se pudo guardar la ruta',
          message: 'El orden de las paradas no se ha guardado. Inténtalo de nuevo.',
          details: e.toString(),
          type: ResultType.error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final Size pantalla = MediaQuery.sizeOf(context);
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: SafeArea(
        child: SizedBox(
          width: pantalla.width.clamp(0, 1180).toDouble(),
          height: pantalla.height * 0.88,
          child: FutureBuilder<PropuestaRutaCompartida>(
            future: _propuesta,
            builder: (BuildContext context, AsyncSnapshot<PropuestaRutaCompartida> snap) {
              final PropuestaRutaCompartida? p = snap.connectionState == ConnectionState.done ? snap.data : null;
              final bool listo = snap.connectionState == ConnectionState.done && !_guardando;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  RutaCompartidaCabecera(
                    titulo: _recurso?.nombreConductor ?? widget.titulo,
                    recursos: widget.recursos,
                    recurso: _recurso,
                    onRecurso: listo ? _cambiarRecurso : null,
                    onCerrar: () => Navigator.of(context).pop(),
                  ),
                  const Divider(height: 1, color: AppColors.gray200),
                  Expanded(
                    child: _Cuerpo(
                      snap: snap,
                      onQuitar: listo && _traslados.length > 1 ? _quitar : null,
                      onReordenar: listo && p != null ? (List<ParadaRuta> o) => _reordenar(p, o) : null,
                    ),
                  ),
                  const Divider(height: 1, color: AppColors.gray200),
                  RutaCompartidaPie(
                    guardando: _guardando,
                    asignar: widget.asignaAlAplicar && _recurso != null,
                    onRecalcular: listo ? _recalcular : null,
                    onAplicar: p == null || p.ruta.paradas.isEmpty || !listo ? null : () => _aplicar(p),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Cuerpo extends StatelessWidget {
  const _Cuerpo({required this.snap, required this.onQuitar, required this.onReordenar});

  final AsyncSnapshot<PropuestaRutaCompartida> snap;
  final ValueChanged<String>? onQuitar;
  final ValueChanged<List<ParadaRuta>>? onReordenar;

  @override
  Widget build(BuildContext context) {
    if (snap.connectionState != ConnectionState.done) {
      return const Center(child: AppLoadingIndicator(message: 'Ubicando direcciones y calculando la ruta…'));
    }
    final PropuestaRutaCompartida? p = snap.data;
    if (snap.hasError || p == null) {
      return RutaCompartidaMensaje(
        icono: Icons.error_outline,
        color: AppColors.error,
        texto: 'No se ha podido calcular la ruta.\n${snap.error ?? ''}',
      );
    }
    if (p.ruta.paradas.isEmpty) {
      return RutaCompartidaMensaje(
        icono: Icons.info_outline,
        color: AppColors.warning,
        texto: 'No hay traslados sin empezar que se puedan ubicar.\n${p.avisos.join('\n')}',
      );
    }
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SizedBox(
            width: 440,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                RutaCompartidaResumen(propuesta: p),
                if (p.avisos.isNotEmpty) RutaCompartidaAvisos(avisos: p.avisos),
                const SizedBox(height: 8),
                Expanded(child: RutaCompartidaParadas(propuesta: p, onQuitar: onQuitar, onReordenar: onReordenar)),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(child: RutaCompartidaMapa(propuesta: p)),
        ],
      ),
    );
  }
}
