import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../bloc/ausencias_event.dart';

/// Estado inmutable del formulario de ausencia y sus reglas
class AusenciaFormDatos {
  const AusenciaFormDatos({
    this.tipo,
    this.inicio,
    this.fin,
    this.parcial = false,
    this.horaInicio,
    this.horaFin,
    this.justificante,
  });

  final TipoAusenciaEntity? tipo;
  final DateTime? inicio;
  final DateTime? fin;

  /// Horario parcial: un solo día con hora de inicio y fin
  final bool parcial;
  final TimeOfDay? horaInicio;
  final TimeOfDay? horaFin;
  final JustificanteAdjunto? justificante;

  AusenciaFormDatos copyWith({
    TipoAusenciaEntity? tipo,
    DateTime? inicio,
    DateTime? fin,
    bool? parcial,
    TimeOfDay? horaInicio,
    TimeOfDay? horaFin,
    JustificanteAdjunto? justificante,
    bool quitarJustificante = false,
  }) {
    return AusenciaFormDatos(
      tipo: tipo ?? this.tipo,
      inicio: inicio ?? this.inicio,
      fin: fin ?? this.fin,
      parcial: parcial ?? this.parcial,
      horaInicio: horaInicio ?? this.horaInicio,
      horaFin: horaFin ?? this.horaFin,
      justificante: quitarJustificante ? null : (justificante ?? this.justificante),
    );
  }

  /// Fecha fin efectiva (en horario parcial es el mismo día)
  DateTime? get finEfectivo => parcial ? inicio : (fin ?? inicio);

  static int _minutos(TimeOfDay t) => t.hour * 60 + t.minute;

  /// Mensaje del primer dato que falta o es incorrecto; `null` si todo está bien
  String? validar() {
    final DateTime? i = inicio;
    final DateTime? f = finEfectivo;
    final TimeOfDay? hi = horaInicio;
    final TimeOfDay? hf = horaFin;
    if (tipo == null) return 'Selecciona el tipo de ausencia que quieres solicitar.';
    if (i == null || f == null) return 'Indica la fecha de la ausencia.';
    if (f.isBefore(i)) return 'La fecha de fin no puede ser anterior a la de inicio.';
    if (parcial && (hi == null || hf == null)) return 'Indica la hora de inicio y de fin.';
    if (parcial && _minutos(hf!) <= _minutos(hi!)) return 'La hora de fin debe ser posterior a la de inicio.';
    if ((tipo?.requiereDocumento ?? false) && justificante == null) {
      return 'Este tipo de ausencia requiere adjuntar un justificante.';
    }
    return null;
  }

  /// Inicio y fin a guardar (con horas si es parcial). Solo si [validar] es `null`
  (DateTime, DateTime)? get periodo {
    final DateTime? i = inicio;
    final DateTime? f = finEfectivo;
    if (i == null || f == null) return null;
    final TimeOfDay? hi = horaInicio;
    final TimeOfDay? hf = horaFin;
    if (parcial && hi != null && hf != null) {
      return (
        DateTime(i.year, i.month, i.day, hi.hour, hi.minute),
        DateTime(i.year, i.month, i.day, hf.hour, hf.minute),
      );
    }
    return (DateUtils.dateOnly(i), DateUtils.dateOnly(f));
  }
}
