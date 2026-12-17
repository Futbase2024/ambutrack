import 'dart:async';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/ordenes/orden_ui_helpers.dart';
import 'package:ambutrack_web/features/vehiculos/domain/repositories/incidencia_vehiculo_repository.dart';
import 'package:flutter/material.dart';

/// Formulario del jefe para dar por resuelta la avería de una orden finalizada.
/// Solución y coste vienen prerrellenados de la orden y son editables.
/// Devuelve true si se ha guardado.
Future<bool?> showConfirmarAveriaDialog(
  BuildContext context, {
  required OrdenReparacionEntity orden,
  required IncidenciaVehiculoEntity averia,
}) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext _) => _ConfirmarAveriaDialog(orden: orden, averia: averia),
  );
}

class _ConfirmarAveriaDialog extends StatefulWidget {
  const _ConfirmarAveriaDialog({required this.orden, required this.averia});

  final OrdenReparacionEntity orden;
  final IncidenciaVehiculoEntity averia;

  @override
  State<_ConfirmarAveriaDialog> createState() => _ConfirmarAveriaDialogState();
}

class _ConfirmarAveriaDialogState extends State<_ConfirmarAveriaDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _solucion = TextEditingController(text: widget.orden.trabajosRealizados ?? '');
  late final TextEditingController _coste = TextEditingController(
    text: GestionFormParse.formatDecimal(widget.orden.costoTotal),
  );
  bool _guardando = false;

  @override
  void dispose() {
    _solucion.dispose();
    _coste.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    setState(() => _guardando = true);
    final DateTime ahora = DateTime.now();
    final IncidenciaVehiculoEntity resuelta = widget.averia.copyWith(
      estado: EstadoIncidencia.resuelta,
      solucionAplicada: _solucion.text.trim(),
      costoReparacion: GestionFormParse.decimal(_coste.text) ?? 0,
      fechaResolucion: ahora,
      updatedAt: ahora,
    );
    try {
      await getIt<IncidenciaVehiculoRepository>().update(resuelta);
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      debugPrint('❌ ConfirmarAveriaDialog: Error al resolver la avería: $e');
      if (!mounted) {
        return;
      }
      setState(() => _guardando = false);
      await showResultDialog(
        context: context,
        title: 'No se pudo confirmar la avería',
        message: mensajeErrorOrden(e.toString()),
        type: ResultType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: GestionFormDialog(
        title: 'Confirmar avería resuelta',
        subtitle: widget.averia.titulo,
        icon: Icons.task_alt,
        formKey: _formKey,
        isEditing: true,
        isSaving: _guardando,
        saveLabel: 'Confirmar',
        onSave: () => unawaited(_guardar()),
        children: <Widget>[
          GestionFormSection(title: 'Orden ${widget.orden.numeroOrden}', first: true),
          GestionFormRow(
            label: 'Solución',
            required: true,
            multiline: true,
            child: GestionTextField(
              controller: _solucion,
              maxLines: 4,
              hint: 'Trabajos realizados',
              validator: (String? v) => (v ?? '').trim().isEmpty ? 'Campo obligatorio' : null,
            ),
          ),
          GestionFormRow(
            label: 'Coste',
            child: GestionMoneyField(controller: _coste),
          ),
        ],
      ),
    );
  }
}
