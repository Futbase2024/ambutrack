part of '../turno_form_dialog.dart';

/// Estado y manejadores del horario del turno (tipo, plantilla, fecha y horas).
///
/// La fecha de fin no se edita: se calcula al guardar (día siguiente si el
/// turno cruza medianoche).
mixin _TurnoFormHorario on State<TurnoFormDialog>, _TurnoFormCatalogos {
  late TextEditingController _horaInicioController;
  late TextEditingController _horaFinController;

  late FocusNode _horaInicioFocusNode;
  late FocusNode _horaFinFocusNode;

  TipoTurno _tipoTurno = TipoTurno.manana;
  @override
  DateTime _fechaInicio = DateTime.now();

  /// Aplica unas horas a los campos y repinta (duración / "termina mañana")
  void _setHoras(String inicio, String fin) {
    setState(() {
      _horaInicioController.text = TurnoFormUtils.formatTimeInput(inicio);
      _horaFinController.text = TurnoFormUtils.formatTimeInput(fin);
    });
  }

  /// Al perder el foco una hora: autoformatear ("8" → "08:00") y repintar
  void _onHoraFocusChanged() {
    if (_horaInicioFocusNode.hasFocus || _horaFinFocusNode.hasFocus) {
      return;
    }
    _onHoraEditingComplete(_horaInicioController);
    _onHoraEditingComplete(_horaFinController);
  }

  /// Selección de un tipo de turno (solo si no hay plantilla seleccionada)
  void _onTipoTurnoSelected(TipoTurno tipo) {
    setState(() {
      _tipoTurno = tipo;
      _idPlantillaSeleccionada = null;
    });
    if (tipo != TipoTurno.personalizado) {
      _setHoras(tipo.horaInicio, tipo.horaFin);
    }
  }

  /// Selección de una plantilla de turno (aplica horas y tipo)
  void _onPlantillaChanged(String? id) {
    final PlantillaTurnoEntity? plantilla =
        _plantillasDisponibles.where((PlantillaTurnoEntity p) => p.id == id).firstOrNull;
    setState(() {
      _idPlantillaSeleccionada = plantilla?.id;
      if (plantilla != null) {
        _tipoTurno = plantilla.tipoTurno;
      }
    });
    if (plantilla != null) {
      _setHoras(plantilla.horaInicio, plantilla.horaFin);
      debugPrint('✅ Plantilla aplicada: ${plantilla.nombre}');
    }
  }

  /// Autoformatear cuando el usuario termina de editar una hora
  void _onHoraEditingComplete(TextEditingController controller) {
    final String formatted = TurnoFormUtils.formatTimeInput(controller.text);
    if (formatted != controller.text) {
      controller.value = TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
    }
    setState(() {});
  }

  Future<void> _selectFecha(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _fechaInicio,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (BuildContext context, Widget? child) {
        return Theme(
          data: Theme.of(context).copyWith(colorScheme: const ColorScheme.light(primary: AppColors.primary)),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _fechaInicio = picked);
    }
  }
}
