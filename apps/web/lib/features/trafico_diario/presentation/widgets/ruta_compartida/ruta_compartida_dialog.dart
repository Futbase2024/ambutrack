import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/core/widgets/loading/app_loading_indicator.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/ruta_compartida/calculo_ruta_compartida.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/ruta_compartida/ruta_compartida_mapa.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/ruta_compartida/ruta_compartida_paradas.dart';
import 'package:flutter/material.dart';

/// Propuesta de ruta compartida de un conductor: paradas en orden, mapa,
/// tiempo total, ahorro y avisos. "Aplicar orden" la guarda en los traslados.
class RutaCompartidaDialog extends StatefulWidget {
  const RutaCompartidaDialog({
    required this.conductor,
    required this.calcular,
    required this.guardar,
    super.key,
  });

  final String conductor;
  final Future<PropuestaRutaCompartida> Function() calcular;
  final Future<void> Function(PropuestaRutaCompartida propuesta) guardar;

  static Future<void> show(BuildContext context, RutaCompartidaDialog dialog) {
    return showDialog<void>(context: context, barrierDismissible: false, builder: (BuildContext _) => dialog);
  }

  @override
  State<RutaCompartidaDialog> createState() => _RutaCompartidaDialogState();
}

class _RutaCompartidaDialogState extends State<RutaCompartidaDialog> {
  late Future<PropuestaRutaCompartida> _propuesta = widget.calcular();
  bool _guardando = false;

  void _recalcular() => setState(() => _propuesta = widget.calcular());

  Future<void> _aplicar(PropuestaRutaCompartida p) async {
    setState(() => _guardando = true);
    try {
      await widget.guardar(p);
      if (!mounted) {
        return;
      }
      await showResultDialog(
        context: context,
        title: 'Ruta guardada',
        message: 'El orden de las ${p.ruta.paradas.length} paradas de ${widget.conductor} se ha guardado.',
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
          width: pantalla.width.clamp(0, 1100).toDouble(),
          height: pantalla.height * 0.85,
          child: FutureBuilder<PropuestaRutaCompartida>(
            future: _propuesta,
            builder: (BuildContext context, AsyncSnapshot<PropuestaRutaCompartida> snap) {
              final PropuestaRutaCompartida? p = snap.data;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _Cabecera(conductor: widget.conductor, onCerrar: () => Navigator.of(context).pop()),
                  const Divider(height: 1, color: AppColors.gray200),
                  Expanded(child: _Cuerpo(snap: snap)),
                  const Divider(height: 1, color: AppColors.gray200),
                  _Pie(
                    guardando: _guardando,
                    onRecalcular: snap.connectionState == ConnectionState.done ? _recalcular : null,
                    onAplicar: p == null || p.ruta.paradas.isEmpty || _guardando ? null : () => _aplicar(p),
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

class _Cabecera extends StatelessWidget {
  const _Cabecera({required this.conductor, required this.onCerrar});

  final String conductor;
  final VoidCallback onCerrar;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 8, 14),
      child: Row(
        children: <Widget>[
          const Icon(Icons.alt_route, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Ruta compartida · $conductor',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.gray900),
            ),
          ),
          IconButton(tooltip: 'Cerrar', onPressed: onCerrar, icon: const Icon(Icons.close)),
        ],
      ),
    );
  }
}

class _Cuerpo extends StatelessWidget {
  const _Cuerpo({required this.snap});

  final AsyncSnapshot<PropuestaRutaCompartida> snap;

  @override
  Widget build(BuildContext context) {
    if (snap.connectionState != ConnectionState.done) {
      return const Center(child: AppLoadingIndicator(message: 'Ubicando direcciones y calculando la ruta…'));
    }
    final PropuestaRutaCompartida? p = snap.data;
    if (snap.hasError || p == null) {
      return _Mensaje(
        icono: Icons.error_outline,
        color: AppColors.error,
        texto: 'No se ha podido calcular la ruta.\n${snap.error ?? ''}',
      );
    }
    if (p.ruta.paradas.isEmpty) {
      return _Mensaje(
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
            width: 420,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                RutaCompartidaResumen(propuesta: p),
                if (p.avisos.isNotEmpty) _Avisos(avisos: p.avisos),
                const SizedBox(height: 8),
                Expanded(child: RutaCompartidaParadas(propuesta: p)),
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

class _Avisos extends StatelessWidget {
  const _Avisos({required this.avisos});

  final List<String> avisos;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          for (final String a in avisos)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Icon(Icons.warning_amber_rounded, size: 15, color: AppColors.warning),
                  const SizedBox(width: 6),
                  Expanded(child: Text(a, style: const TextStyle(fontSize: 12, color: AppColors.gray800))),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Mensaje extends StatelessWidget {
  const _Mensaje({required this.icono, required this.color, required this.texto});

  final IconData icono;
  final Color color;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icono, size: 48, color: color),
            const SizedBox(height: 12),
            Text(texto, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, color: AppColors.gray700)),
          ],
        ),
      ),
    );
  }
}

class _Pie extends StatelessWidget {
  const _Pie({required this.guardando, required this.onRecalcular, required this.onAplicar});

  final bool guardando;
  final VoidCallback? onRecalcular;
  final VoidCallback? onAplicar;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      child: Row(
        children: <Widget>[
          OutlinedButton.icon(
            onPressed: onRecalcular,
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Volver a calcular'),
          ),
          const Spacer(),
          FilledButton.icon(
            onPressed: onAplicar,
            icon: guardando
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.save, size: 18),
            label: const Text('Aplicar orden'),
          ),
        ],
      ),
    );
  }
}
