import 'dart:async';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form.dart';
import 'package:ambutrack_web/features/taller/domain/repositories/cita_mantenimiento_repository.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/citas/programar_cita_fields.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/ordenes/orden_ui_helpers.dart';
import 'package:flutter/material.dart';

/// Abre el formulario para programar una cita de revisión, reparación o ITV
/// (`fn_jm_programar_cita`). Devuelve true si se ha creado.
Future<bool?> showProgramarCitaDialog(
  BuildContext context, {
  required List<VehiculoEntity> vehiculos,
  required List<TallerEntity> talleres,
  String? vehiculoId,
}) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext _) => ProgramarCitaDialog(vehiculos: vehiculos, talleres: talleres, vehiculoId: vehiculoId),
  );
}

/// Formulario de cita: crea el mantenimiento o la ITV y avisa a tráfico (opcional)
class ProgramarCitaDialog extends StatefulWidget {
  const ProgramarCitaDialog({required this.vehiculos, required this.talleres, this.vehiculoId, super.key});

  final List<VehiculoEntity> vehiculos;
  final List<TallerEntity> talleres;
  final String? vehiculoId;

  @override
  State<ProgramarCitaDialog> createState() => _ProgramarCitaDialogState();
}

class _ProgramarCitaDialogState extends State<ProgramarCitaDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _descripcion = TextEditingController();
  late ProgramarCitaValores _valores = ProgramarCitaValores.inicial(vehiculoId: widget.vehiculoId);
  bool _guardando = false;

  @override
  void dispose() {
    _descripcion.dispose();
    super.dispose();
  }

  DateTime _en(TimeOfDay hora) =>
      DateTime(_valores.fecha!.year, _valores.fecha!.month, _valores.fecha!.day, hora.hour, hora.minute);

  Future<void> _guardar() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final DateTime inicio = _en(_valores.horaInicio!);
    final DateTime fin = _en(_valores.horaFin!);
    if (!fin.isAfter(inicio)) {
      await _error('La hora de fin debe ser posterior a la de inicio.');
      return;
    }
    setState(() => _guardando = true);
    try {
      await getIt<CitaMantenimientoRepository>().programarCita(
        vehiculoId: _valores.vehiculoId!,
        tipo: _valores.tipo,
        inicio: inicio,
        fin: fin,
        tallerId: _valores.tallerId,
        descripcion: _descripcion.text.trim().isEmpty ? null : _descripcion.text.trim(),
        avisarTrafico: _valores.avisarTrafico,
      );
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      debugPrint('❌ ProgramarCitaDialog: Error al programar la cita: $e');
      if (mounted) {
        setState(() => _guardando = false);
        await _error(mensajeErrorOrden(e.toString()));
      }
    }
  }

  Future<void> _error(String mensaje) => showResultDialog(
    context: context,
    title: 'No se pudo programar la cita',
    message: mensaje,
    type: ResultType.error,
  );

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: GestionFormDialog(
        title: 'Programar cita',
        icon: Icons.event_available_outlined,
        formKey: _formKey,
        isSaving: _guardando,
        saveLabel: 'Programar',
        onSave: () => unawaited(_guardar()),
        children: <Widget>[
          ProgramarCitaFields(
            valores: _valores,
            descripcion: _descripcion,
            vehiculos: widget.vehiculos,
            talleres: widget.talleres,
            onChanged: (ProgramarCitaValores v) => setState(() => _valores = v),
          ),
        ],
      ),
    );
  }
}
