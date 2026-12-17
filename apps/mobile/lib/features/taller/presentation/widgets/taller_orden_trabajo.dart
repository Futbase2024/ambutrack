import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/taller_orden_detalle_cubit.dart';
import 'taller_campos.dart';
import 'taller_resultado.dart';

/// Trabajo realizado, horas de mano de obra y km de salida (editable mientras la orden no esté cerrada)
class TallerOrdenTrabajo extends StatefulWidget {
  const TallerOrdenTrabajo({super.key, required this.orden});

  final OrdenReparacionEntity orden;

  @override
  State<TallerOrdenTrabajo> createState() => _TallerOrdenTrabajoState();
}

class _TallerOrdenTrabajoState extends State<TallerOrdenTrabajo> {
  late final TextEditingController _trabajos = TextEditingController(text: widget.orden.trabajosRealizados ?? '');
  late final TextEditingController _horas = TextEditingController(
    text: widget.orden.manoObraHoras > 0 ? widget.orden.manoObraHoras.toString().replaceAll('.', ',') : '',
  );
  late final TextEditingController _km = TextEditingController(text: widget.orden.kilometrajeSalida?.toString() ?? '');

  @override
  void dispose() {
    _trabajos.dispose();
    _horas.dispose();
    _km.dispose();
    super.dispose();
  }

  double? get _horasValor => double.tryParse(_horas.text.trim().replaceAll(',', '.'));
  int? get _kmValor => int.tryParse(_km.text.trim());

  bool get _valido =>
      _trabajos.text.trim().isNotEmpty &&
      (_horas.text.trim().isEmpty || (_horasValor ?? -1) >= 0) &&
      (_km.text.trim().isEmpty || _kmValor != null);

  Future<void> _guardar() async {
    final TallerOrdenDetalleCubit cubit = context.read<TallerOrdenDetalleCubit>();
    FocusScope.of(context).unfocus();
    final bool ok = await cubit.guardarTrabajo(trabajos: _trabajos.text, horas: _horasValor, kmSalida: _kmValor);
    if (mounted) {
      await resultadoTaller(
        context,
        ok: ok,
        titulo: 'Trabajo guardado',
        mensaje: 'Se ha guardado el trabajo realizado.',
        error: cubit.state.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool guardando = context.select((TallerOrdenDetalleCubit c) => c.state.guardando);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const TallerEtiqueta('Trabajo realizado'),
        TextField(
          controller: _trabajos,
          enabled: !guardando,
          minLines: 3,
          maxLines: 8,
          textInputAction: TextInputAction.newline,
          onChanged: (_) => setState(() {}),
          decoration: decoracionTaller('Qué se ha revisado, cambiado o reparado...'),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: _CampoNumero(
                etiqueta: 'Horas de mano de obra',
                controller: _horas,
                decimal: true,
                enabled: !guardando,
                onChanged: () => setState(() {}),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _CampoNumero(
                etiqueta: 'Km de salida',
                controller: _km,
                decimal: false,
                enabled: !guardando,
                onChanged: () => setState(() {}),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        TallerBotonPrincipal(
          texto: 'Guardar trabajo',
          icono: Icons.save_outlined,
          onPressed: guardando || !_valido ? null : _guardar,
        ),
      ],
    );
  }
}

class _CampoNumero extends StatelessWidget {
  const _CampoNumero({
    required this.etiqueta,
    required this.controller,
    required this.decimal,
    required this.enabled,
    required this.onChanged,
  });

  final String etiqueta;
  final TextEditingController controller;
  final bool decimal;
  final bool enabled;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TallerEtiqueta(etiqueta),
        TextField(
          controller: controller,
          enabled: enabled,
          keyboardType: TextInputType.numberWithOptions(decimal: decimal),
          inputFormatters: <TextInputFormatter>[
            FilteringTextInputFormatter.allow(decimal ? RegExp(r'[0-9.,]') : RegExp(r'[0-9]')),
          ],
          textInputAction: TextInputAction.done,
          onChanged: (_) => onChanged(),
          decoration: decoracionTaller(decimal ? '0' : '-'),
        ),
      ],
    );
  }
}
