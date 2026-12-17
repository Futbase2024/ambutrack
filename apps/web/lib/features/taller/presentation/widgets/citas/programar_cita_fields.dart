import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/form/taller_form_components.dart';
import 'package:flutter/material.dart';

/// Valores no textuales del formulario de cita (inmutable)
class ProgramarCitaValores {
  const ProgramarCitaValores({
    required this.tipo,
    required this.avisarTrafico,
    this.vehiculoId,
    this.tallerId,
    this.fecha,
    this.horaInicio,
    this.horaFin,
  });

  /// Mañana de 09:00 a 10:00, revisión, avisando a tráfico
  factory ProgramarCitaValores.inicial({String? vehiculoId}) {
    final DateTime hoy = DateTime.now();
    return ProgramarCitaValores(
      tipo: TipoCitaMantenimiento.revision,
      avisarTrafico: true,
      vehiculoId: vehiculoId,
      fecha: DateTime(hoy.year, hoy.month, hoy.day + 1),
      horaInicio: const TimeOfDay(hour: 9, minute: 0),
      horaFin: const TimeOfDay(hour: 10, minute: 0),
    );
  }

  final TipoCitaMantenimiento tipo;
  final bool avisarTrafico;
  final String? vehiculoId;
  final String? tallerId;
  final DateTime? fecha;
  final TimeOfDay? horaInicio;
  final TimeOfDay? horaFin;

  ProgramarCitaValores copyWith({
    TipoCitaMantenimiento? tipo,
    bool? avisarTrafico,
    String? vehiculoId,
    String? tallerId,
    DateTime? fecha,
    TimeOfDay? horaInicio,
    TimeOfDay? horaFin,
  }) => ProgramarCitaValores(
    tipo: tipo ?? this.tipo,
    avisarTrafico: avisarTrafico ?? this.avisarTrafico,
    vehiculoId: vehiculoId ?? this.vehiculoId,
    tallerId: tallerId ?? this.tallerId,
    fecha: fecha ?? this.fecha,
    horaInicio: horaInicio ?? this.horaInicio,
    horaFin: horaFin ?? this.horaFin,
  );
}

/// Campos del formulario de cita
class ProgramarCitaFields extends StatelessWidget {
  const ProgramarCitaFields({
    required this.valores,
    required this.descripcion,
    required this.vehiculos,
    required this.talleres,
    required this.onChanged,
    super.key,
  });

  final ProgramarCitaValores valores;
  final TextEditingController descripcion;
  final List<VehiculoEntity> vehiculos;
  final List<TallerEntity> talleres;
  final ValueChanged<ProgramarCitaValores> onChanged;

  @override
  Widget build(BuildContext context) {
    final DateTime hoy = DateTime.now();
    final ProgramarCitaValores v = valores;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const GestionFormSection(title: 'Cita', first: true),
        GestionFormColumns(
          children: <Widget>[
            GestionFormRow(
              label: 'Vehículo',
              required: true,
              child: GestionSearchField<String>(
                value: v.vehiculoId,
                required: true,
                hint: 'Buscar matrícula',
                options: vehiculos
                    .map((VehiculoEntity e) => GestionOption<String>(e.id, e.matricula))
                    .toList(growable: false),
                onChanged: (String? id) => onChanged(v.copyWith(vehiculoId: id)),
              ),
            ),
            GestionFormRow(
              label: 'Tipo',
              required: true,
              child: GestionDropdownField<TipoCitaMantenimiento>(
                value: v.tipo,
                required: true,
                options: gestionOptionsOf<TipoCitaMantenimiento>(
                  TipoCitaMantenimiento.values,
                  (TipoCitaMantenimiento t) => t.nombre,
                ),
                onChanged: (TipoCitaMantenimiento? t) => t == null ? null : onChanged(v.copyWith(tipo: t)),
              ),
            ),
          ],
        ),
        GestionFormColumns(
          children: <Widget>[
            GestionFormRow(
              label: 'Fecha',
              required: true,
              child: GestionDateField(
                value: v.fecha,
                required: true,
                firstDate: DateTime(hoy.year, hoy.month, hoy.day),
                lastDate: DateTime(hoy.year + 2, hoy.month, hoy.day),
                onChanged: (DateTime? f) => f == null ? null : onChanged(v.copyWith(fecha: f)),
              ),
            ),
            GestionFormRow(
              label: 'Taller',
              child: GestionSearchField<String>(
                value: v.tallerId,
                hint: 'Buscar taller',
                options: talleres
                    .map((TallerEntity t) => GestionOption<String>(t.id, t.nombre))
                    .toList(growable: false),
                onChanged: (String? id) => onChanged(v.copyWith(tallerId: id)),
              ),
            ),
          ],
        ),
        GestionFormColumns(
          children: <Widget>[
            GestionFormRow(
              label: 'Hora inicio',
              required: true,
              child: GestionTimeField(
                value: v.horaInicio,
                required: true,
                onChanged: (TimeOfDay? h) => h == null ? null : onChanged(v.copyWith(horaInicio: h)),
              ),
            ),
            GestionFormRow(
              label: 'Hora fin',
              required: true,
              child: GestionTimeField(
                value: v.horaFin,
                required: true,
                onChanged: (TimeOfDay? h) => h == null ? null : onChanged(v.copyWith(horaFin: h)),
              ),
            ),
          ],
        ),
        GestionFormRow(
          label: 'Descripción',
          multiline: true,
          child: GestionTextField(
            controller: descripcion,
            maxLines: 3,
            hint: 'Motivo de la cita, trabajos previstos…',
          ),
        ),
        GestionFormRow(
          label: 'Tráfico',
          child: GestionCheckField(
            value: v.avisarTrafico,
            text: 'Avisar a tráfico (el vehículo no estará disponible)',
            onChanged: (bool b) => onChanged(v.copyWith(avisarTrafico: b)),
          ),
        ),
      ],
    );
  }
}
