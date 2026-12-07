import 'package:equatable/equatable.dart';

/// Datos del servicio (cabecera) que interesan al ver un traslado
///
/// Se leen embebidos desde `servicios` vía `traslados.id_servicio`
/// (solo lectura: nunca se envían al guardar el traslado).
class TrasladoDatosServicioEntity extends Equatable {
  const TrasladoDatosServicioEntity({
    this.requiereVuelta,
    this.horaRecogida,
    this.horaVuelta,
    this.tipoRecurrencia,
    this.observaciones,
    this.observacionesMedicas,
  });

  final bool? requiereVuelta;

  /// Hora de recogida de la ida (formato `HH:mm`)
  final String? horaRecogida;

  /// Hora de recogida de la vuelta (formato `HH:mm`)
  final String? horaVuelta;

  /// 'unico', 'diario', 'semanal', 'semanas_alternas', 'dias_alternos', 'mensual', 'especifico'
  final String? tipoRecurrencia;

  final String? observaciones;
  final String? observacionesMedicas;

  @override
  List<Object?> get props => <Object?>[
        requiereVuelta,
        horaRecogida,
        horaVuelta,
        tipoRecurrencia,
        observaciones,
        observacionesMedicas,
      ];
}
